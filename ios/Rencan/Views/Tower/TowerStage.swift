import Foundation
import Observation
import RencanCore

/// 節奏與特效的數字，照介面稿。
private enum Metrics {
    static let numberSeconds: Double = 0.72
    static let bigNumberSeconds: Double = 0.95
    static let stoneSeconds: Double = 1.2
    static let strikeWeight: Double = 0.7
    static let skillWeight: Double = 1.6
    /// 離開不到這麼久（控制中心拉下來、看一眼洞府）就接著打，不重算
    static let shortLeaveSeconds: Double = 60
    /// 打贏的卡幾秒自己收
    static let wonCardSeconds: Double = 3
    /// 特效的位置散開用：黃金比例的小數部分，連續的編號不會落在一起，也不用亂數
    static let scatter = 0.618_034
}

/// 戰場上一個會自己消失的東西：傷害數字、招式特效、飛走的靈石。
struct TowerEffect: Identifiable, Equatable {
    enum Kind: Equatable {
        case number(Double, isSkill: Bool)
        case skill(MoveGroup)
        case stones(isBoss: Bool)
    }

    let id: Int
    let kind: Kind
    /// 什麼時候開始（timeIntervalSinceReferenceDate），可以是稍後：等劍打中的那一格
    let start: Double
    let seconds: Double

    var isSkill: Bool {
        if case .skill = kind { return true }
        return false
    }

    /// 0 到 1，每一個編號固定一個值，位置散開用。
    func spread(_ salt: Int = 0) -> Double {
        (Double(id * (salt + 1)) * Metrics.scatter).truncatingRemainder(dividingBy: 1)
    }
}

/// 疊在戰場上的卡。卡開著的時候後面照樣在打。
enum TowerCard: Equatable {
    case won(cleared: TowerProgress, stones: Int)
    case lost(TowerTarget, healthLeft: Double, hint: TowerBossHint)
    case returned(TowerRun)
}

/// 開著的戰場（2026-12-22）：每 0.1 秒叫 RencanCore 的 TowerBattle 走一拍，把這一拍發生的事換成
/// 畫面要播的東西（什麼時候揮劍、數字什麼時候跳、妖怪什麼時候倒）。傷害與輸贏這裡都不算。
/// 進度只在離開、進背景、升招式、關主戰結束時交給 TowerCenter 存，不是每拍存。
@MainActor
@Observable
final class TowerStage {
    private(set) var battle: TowerBattle
    private(set) var force: TowerForce
    private(set) var digest: Digest
    private(set) var effects: [TowerEffect] = []
    private(set) var moments = TowerMoments()
    private(set) var swungAt: Double?
    /// 目前境界的逐格圖；沒有圖就是 nil，用靜態圖。
    private(set) var clips: TowerHeroClips?
    /// 招式的逐格圖；讀不到圖的不在裡面。
    private(set) var skillSheets: [MoveGroup: TowerSheet] = [:]
    /// UI 測試把畫面停在這一刻（打中的那一格）；平常是 nil。
    private(set) var frozenAt: Double?
    private(set) var isRunning = false
    var card: TowerCard?
    /// 減少動態、低耗電時不放特效與動作，只跳數字；戰鬥照打。
    var isStill = false
    /// 招式還沒打中時，血條先停在打中前的血量；平常是 nil，照戰鬥的血量畫。
    private var heldHealth: Double?
    /// 血條要畫的血量。
    var shownHealth: Double { heldHealth ?? battle.health }

    private let towers: TowerCenter
    private var leftAt: Double?
    private var nextId = 0
    /// 只給 UI 測試的 jump(to:) 用
    private var hasJumped = false

    init(digest: Digest, towers: TowerCenter) {
        let power = TowerPower(digest: digest)
        let mine = TowerForce(power: power, progress: towers.progress)
        self.digest = digest
        self.towers = towers
        force = mine
        battle = TowerBattle(progress: towers.progress, force: mine)
    }

    private var now: Double { Date().timeIntervalSinceReferenceDate }
    /// 這一境揮一劍的節奏：揮多久、什麼時候砍到。
    var swing: TowerSwing { TowerSwing.forRealm(digest.realm?.standing.realmIndex) }

    // MARK: 開始與離開

    /// 戰場出現或回到前景。離開夠久才重新結算；有夠久的離線成果就出「你回來了」。
    func resume() {
        guard !isRunning else { return }
        isRunning = true
        let away = leftAt.map { now - $0 }
        towers.beginWatching(digest: digest, now: Date())
        if let away, away < Metrics.shortLeaveSeconds {
            battle.adoptSpending(from: towers.progress)
            refreshForce()
        } else {
            force = TowerForce(power: TowerPower(digest: digest), progress: towers.progress)
            battle = TowerBattle(progress: towers.progress, force: force)
            moments = TowerMoments(appearedAt: now)
        }
        if towers.hasReturnReport {
            card = .returned(towers.pendingRun)
        } else {
            towers.collectReturn()
        }
    }

    /// 收起來、進背景、打開洞府。
    func suspend() {
        guard isRunning else { return }
        isRunning = false
        leftAt = now
        effects = []
        heldHealth = nil
        towers.endWatching(battle.progress, now: Date())
    }

    func update(digest latest: Digest) {
        digest = latest
        refreshForce()
    }

    /// 讀目前境界那一套與招式的圖。讀到一半離開或換了境界，就不留。
    func loadArt() async {
        let realmIndex = digest.realm?.standing.realmIndex ?? RencanPortrait.firstRealm
        let latest = await TowerHeroClips.load(realmIndex: realmIndex, swing: swing)
        guard !Task.isCancelled else { return }
        clips = latest
        guard skillSheets.isEmpty else { return }
        let sheets = await TowerSkillArt.loadAll()
        guard !Task.isCancelled else { return }
        skillSheets = sheets
    }

    /// 離開戰場：圖全部放掉。
    func releaseArt() {
        clips = nil
        skillSheets = [:]
    }

    private func refreshForce() {
        force = TowerForce(power: TowerPower(digest: digest), progress: battle.progress)
    }

    // MARK: 打

    /// 照拍子一直打，直到畫面收起來（工作被取消）。用固定的時間點排下一拍，睡過頭不會越拖越慢；
    /// 卡住太久就從現在重新排，不一口氣補打。
    func run() async {
        let clock = ContinuousClock()
        let beat = Duration.seconds(TowerTables.beatSeconds)
        var next = clock.now + beat
        while !Task.isCancelled {
            do {
                try await clock.sleep(until: next)
            } catch {
                return
            }
            advance()
            next = max(next, clock.now - beat) + beat
        }
    }

    func advance() {
        advance(at: now)
    }

    private func advance(at time: Double) {
        effects.removeAll { $0.start + $0.seconds < time }
        let before = battle.health
        let events = battle.advance(force: force, swing: swing)
        holdHealth(from: before, events: events)
        play(events, at: time)
    }

    func tapMonster() {
        play(battle.tap(force: force), at: now)
    }

    func callBoss() {
        card = nil
        play(battle.callBoss(), at: now)
    }

    /// 升一級。升不上去（靈石不夠、到頂）就什麼都不變。
    func upgrade(_ group: MoveGroup) {
        let result = TowerReporter.upgrade(group, progress: battle.progress, digest: digest)
        guard case .upgraded(let next) = result else { return }
        battle.adoptSpending(from: next)
        refreshForce()
        towers.keep(battle.progress, now: Date())
    }

    /// 把卡收掉。「你回來了」收掉就算看過。
    func closeCard() {
        if case .returned = card {
            towers.collectReturn()
        }
        card = nil
    }

    /// 打贏的卡過幾秒自己收，人不在旁邊也不會一直擋著。
    func closeWonCardLater() async {
        guard case .won = card, await Task.pause(seconds: Metrics.wonCardSeconds) else { return }
        if case .won = card {
            card = nil
        }
    }

    // MARK: 把發生的事排進畫面

    private func play(_ events: [TowerEvent], at time: Double) {
        // 這一拍最後一下是什麼時候打到的，倒下與靈石跟著它（招式等到打中格）
        var landedAt = time
        for event in events {
            switch event {
            case .swung:
                swungAt = time - swing.headStart
            case .strike(let damage, _):
                show(.number(damage, isSkill: false), at: time)
                react(at: time, weight: Metrics.strikeWeight)
            case .skill(let group, let damage):
                landedAt = time + skillDelay(group)
                show(.skill(group), at: time)
                show(.number(damage, isSkill: true), at: landedAt)
                react(to: group, at: landedAt)
            case .defeated:
                fall(at: landedAt, isBoss: false)
            case .bossDefeated(let cleared, let stones):
                fall(at: landedAt, isBoss: true)
                card = .won(cleared: cleared, stones: stones)
                HapticsService.success()
                towers.keep(battle.progress, now: Date())
            case .bossEscaped(let target, let healthLeft):
                let hint = TowerReporter.bossHint(battle.progress, digest: digest)
                card = .lost(target, healthLeft: healthLeft, hint: hint)
                towers.keep(battle.progress, now: Date())
            case .appeared:
                moments = TowerMoments(appearedAt: time)
            }
        }
    }

    private func fall(at time: Double, isBoss: Bool) {
        moments.defeatedAt = time
        show(.stones(isBoss: isBoss), at: time)
    }

    /// 招式放出來之後幾秒才打中。沒有圖、不放特效時就是現在。
    private func skillDelay(_ group: MoveGroup) -> Double {
        !isStill && skillSheets[group] != nil ? TowerSkillArt.timing.hitSeconds : 0
    }

    /// 傷害在放招那一拍就算好了，血條等到打中那一格才扣；同一拍普通攻擊扣的先扣。
    private func holdHealth(from before: Double, events: [TowerEvent]) {
        var delay: Double = 0
        var struck: Double = 0
        for event in events {
            switch event {
            case .skill(let group, _):
                delay = max(delay, skillDelay(group))
            case .strike(let damage, _):
                struck += damage
            case .appeared:
                heldHealth = nil
            default:
                break
            }
        }
        guard delay > 0 else { return }
        heldHealth = max(battle.health, before - struck)
        Task {
            guard await Task.pause(seconds: delay) else { return }
            heldHealth = nil
        }
    }

    private func react(to group: MoveGroup, at time: Double) {
        guard skillDelay(group) > 0 else {
            react(at: time, weight: Metrics.skillWeight)
            return
        }
        moments.reactedAt = time
        moments.reaction = TowerSkillArt.table[group]?.reaction
    }

    private func react(at time: Double, weight: Double) {
        guard !isStill else { return }
        moments.hitAt = time
        moments.hitWeight = weight
        moments.hitLean = Double(nextId % 3 - 1)
    }

    private func show(_ kind: TowerEffect.Kind, at time: Double) {
        if isStill {
            guard case .number = kind else { return }
        }
        nextId += 1
        effects.append(
            TowerEffect(id: nextId, kind: kind, start: time, seconds: seconds(of: kind))
        )
    }

    private func seconds(of kind: TowerEffect.Kind) -> Double {
        switch kind {
        case .number(_, let isSkill):
            return isSkill ? Metrics.bigNumberSeconds : Metrics.numberSeconds
        case .skill:
            return TowerSkillArt.timing.seconds
        case .stones:
            return Metrics.stoneSeconds
        }
    }
}

#if DEBUG
    extension TowerStage {
        /// UI 測試用：不等時間，一口氣走到想截圖的那一刻（UITestSupport 的 -rencanTower）。
        /// 只跳一次，看完洞府回來不再跳。
        func jump(to scene: UITestSupport.TowerScene) {
            guard !hasJumped else { return }
            hasJumped = true
            if scene == .hit {
                freezeAtHit()
                return
            }
            for _ in 0..<UITestSupport.towerJumpBeats {
                switch scene {
                case .boss:
                    let isHalfway = battle.bossBeatsLeft <= TowerTables.bossBeats / 2
                    if battle.target.isBoss, isHalfway { return }
                case .won:
                    if case .won = card { return }
                case .lost:
                    if case .lost = card { return }
                case .away, .hit, .skill, .off:
                    return
                }
                advance()
            }
        }

        /// 放一招，畫面停在打中那一格的後半（妖怪的反應已經到位）。圖要先讀好。
        func freezeAtSkill(_ group: MoveGroup) {
            isStill = false
            card = nil
            let start = now
            let damage = force.skillDamage(group, against: battle.target.weakness)
            moments = TowerMoments()
            play([.skill(group, damage: damage)], at: start)
            let timing = TowerSkillArt.timing
            let hitFrame = Double(timing.frameMilliseconds[timing.hitFrame]) / 1000
            frozenAt = start + timing.hitSeconds + hitFrame * 0.9
        }

        /// 一拍一拍走到第一劍砍中，畫面停在砍到的那一格的中間。
        private func freezeAtHit() {
            isStill = false
            card = nil
            let start = now
            for beat in 0..<UITestSupport.towerJumpBeats {
                advance(at: start + Double(beat) * TowerTables.beatSeconds)
                if effects.isEmpty { continue }
                let hitFrame = swing.frameMilliseconds[swing.hitFrame]
                let half = Double(hitFrame) / 2 / 1000
                card = nil
                frozenAt = (swungAt ?? start) + swing.hitSeconds + half
                return
            }
        }
    }
#endif
