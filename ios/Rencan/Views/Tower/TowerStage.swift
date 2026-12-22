import Foundation
import Observation
import RencanCore

/// 節奏，照介面稿。
private enum Metrics {
    /// 離開不到這麼久（控制中心拉下來、看一眼洞府）就接著打，不重算
    static let shortLeaveSeconds: Double = 60
    /// 連按時大招一發一發丟，每發隔多久
    static let throwGap: Double = 0.3
    /// 關主倒下到出卡：等牠飛走，再停一下
    static let wonCardDelay: Double = 1.05
}

/// 開著的戰場（2026-12-22）：每 0.1 秒叫 RencanCore 的 TowerBattle 走一拍，把這一拍發生的事交給
/// TowerShow 播（什麼時候揮劍、數字什麼時候跳、妖怪什麼時候倒）。傷害與輸贏這裡都不算。
/// 大招按下去就算好、就交給 TowerCenter 存，畫面再排隊一發一發播；播完之前戰鬥先不往下走，
/// 中途離開也不會少。
@MainActor
@Observable
final class TowerStage {
    private(set) var battle: TowerBattle
    private(set) var force: TowerForce
    private(set) var digest: Digest
    /// 正在播的特效與動作。
    let show = TowerShow()
    /// UI 測試把畫面停在這一刻（打中的那一格）；平常是 nil。
    private(set) var frozenAt: Double?
    private(set) var isRunning = false
    var card: TowerCard?
    /// 丟出去、還沒打中的大招，照順序播。
    private var queue: [TowerBlow] = []
    private var playing: Task<Void, Never>?
    /// 關主還沒落地就先按的，還沒用掉招。
    private var early: [MoveGroup] = []
    /// 已經算進戰鬥、但畫面還沒打中的格數，血條先留著。
    private var heldCells = 0
    /// 正在躲起來的關主：戰鬥已經換成小怪，畫面等牠滑出去再換。
    private var leaving: TowerTarget?
    private var leaveEndsAt: Double = 0

    private let towers: TowerCenter
    private var leftAt: Double?
    /// UI 測試停在哪一門的特效；平常是 nil。
    private(set) var shownSkill: MoveKey?
    /// 只給 UI 測試的 jump(to:) 用
    private var hasJumped = false

    init(digest: Digest, towers: TowerCenter) {
        let mine = TowerForce(power: TowerPower(digest: digest))
        self.digest = digest
        self.towers = towers
        force = mine
        battle = TowerBattle(progress: towers.progress, force: mine)
    }

    private var now: Double { Date().timeIntervalSinceReferenceDate }
    /// 這一境揮一劍的節奏：揮多久、什麼時候砍到。
    var swing: TowerSwing { TowerSwing.forRealm(digest.realm?.standing.realmIndex) }
    /// 畫面上站著的是誰。
    var shownTarget: TowerTarget { leaving ?? battle.target }
    /// 血條上關主還剩幾格。
    var shownCells: Int { battle.shownProgress.bossCells + heldCells }
    /// 眼前這一隻已經倒下。
    var isMonsterDown: Bool {
        shownTarget.isBoss ? shownCells <= 0 : battle.health <= 0
    }

    // MARK: 開始與離開

    /// 戰場出現或回到前景。離開夠久才重新結算；有夠久的離線成果就出「你回來了」。
    func resume() {
        guard !isRunning else { return }
        isRunning = true
        let away = leftAt.map { now - $0 }
        towers.beginWatching(digest: digest, now: Date())
        refreshForce()
        if let away, away < Metrics.shortLeaveSeconds {
            battle.adoptSpending(from: towers.progress)
            battle.adoptCharges(from: towers.progress)
        } else {
            battle = TowerBattle(progress: towers.progress, force: force)
            show.appear(at: now, isBoss: battle.target.isBoss)
        }
        if towers.hasReturnReport {
            card = .returned(towers.pendingRun)
        } else {
            towers.collectReturn()
        }
    }

    /// 收起來、進背景、打開洞府。還沒播完的大招不播了，血已經算過；關主倒了的話回來直接看卡。
    func suspend() {
        guard isRunning else { return }
        isRunning = false
        leftAt = now
        playing?.cancel()
        playing = nil
        show.stop()
        if let won = queue.compactMap(\.won).last {
            show.fall(at: now, isBoss: true)
            card = won
        }
        queue = []
        early = []
        heldCells = 0
        finishLeaving(at: now)
        towers.endWatching(battle.progress, now: Date())
    }

    /// 資料變了。戰場開著時 Siri 也能記一筆，多拿到的大招要補進正在打的這一場。
    func update(digest latest: Digest) {
        digest = latest
        refreshForce()
        guard isRunning, towers.collectCharges(digest: latest) > 0 else { return }
        battle.adoptCharges(from: towers.progress)
    }

    private func refreshForce() {
        force = TowerForce(power: TowerPower(digest: digest))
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
            advance(at: now)
            next = max(next, clock.now - beat) + beat
        }
    }

    private func advance(at time: Double) {
        show.clearEffects(before: time)
        guard queue.isEmpty else { return }
        if leaving != nil {
            guard time >= leaveEndsAt else { return }
            finishLeaving(at: time)
        }
        let target = battle.target
        play(battle.advance(force: force, swing: swing), against: target, at: time)
        guard !early.isEmpty, !battle.isBossEntering else { return }
        let groups = early
        early = []
        for group in groups {
            throwCharge(group)
        }
    }

    func tapMonster() {
        guard queue.isEmpty, leaving == nil else { return }
        let target = battle.target
        play(battle.tap(force: force), against: target, at: now)
    }

    /// 把卡收掉。「你回來了」收掉就算看過。
    func closeCard() {
        if case .returned = card {
            towers.collectReturn()
        }
        card = nil
    }

    /// target 是這一拍開始前站在那裡的那一隻。
    private func play(_ events: [TowerEvent], against target: TowerTarget, at time: Double) {
        for event in events {
            switch event {
            case .swung:
                show.swing(at: time - swing.headStart)
            case .strike(let damage, _):
                show.strike(damage, at: time)
            case .defeated:
                show.fall(at: time, isBoss: false)
            case .bossLeft:
                leave(target, at: time)
            case .appeared:
                // 關主還在往外滑，等牠出去再換（finishLeaving）
                if leaving == nil {
                    show.appear(at: time, isBoss: battle.target.isBoss)
                }
            case .thrown, .bossDefeated:
                // 只有丟大招才會有，在 throwCharge 排隊
                break
            }
        }
    }

    /// 大招丟完，關主滑出去。不放動作時直接換。
    private func leave(_ target: TowerTarget, at time: Double) {
        guard !show.isStill else { return }
        leaving = target
        leaveEndsAt = time + TowerMotion.leaveSeconds
        show.leave(at: time)
    }

    private func finishLeaving(at time: Double) {
        guard leaving != nil else { return }
        leaving = nil
        if !battle.target.isBoss {
            show.appear(at: time, isBoss: false)
        }
    }

    // MARK: 丟大招

    /// 丟這一排的下一發。關主還在掉下來就先記著，落地馬上丟；沒有招、小怪在場、關主已經倒了
    /// 就什麼都不做。
    func throwCharge(_ group: MoveGroup) {
        if battle.isBossEntering {
            early.append(group)
            return
        }
        var thrown: TowerBlow?
        for event in battle.throwCharge(group) {
            switch event {
            case .thrown(let key, let cells, let isWeakness):
                thrown = TowerBlow(key: key, cells: cells, isWeakness: isWeakness)
            case .bossDefeated(let cleared, let stones):
                thrown?.won = .won(cleared: cleared, stones: stones)
            default:
                break
            }
        }
        guard let blow = thrown else { return }
        heldCells += blow.cells
        queue.append(blow)
        towers.keep(battle.progress, now: Date())
        if playing == nil {
            playing = Task { await playQueue() }
        }
    }

    /// 一發一發播。關主倒下的那一發要等牠飛走、卡出來才算播完，戰鬥才接著換下一隻。
    private func playQueue() async {
        while let blow = queue.first {
            let delay = show.cast(blow.key, at: now, swing: swing)
            guard await Task.pause(seconds: delay) else { return }
            heldCells -= blow.cells
            show.land(blow, at: now)
            if let won = blow.won {
                let wait = show.isStill ? 0 : Metrics.wonCardDelay
                guard await Task.pause(seconds: wait) else { return }
                card = won
            }
            queue.removeFirst()
            guard await Task.pause(seconds: Metrics.throwGap - delay) else { return }
        }
        playing = nil
    }
}

#if DEBUG
    extension TowerStage {
        /// UI 測試用：不等時間，一口氣走到想截圖的那一刻（UITestSupport 的 -rencanTower）。
        /// 只跳一次，看完洞府回來不再跳。
        func jump(to scene: UITestSupport.TowerScene) {
            guard !hasJumped else { return }
            hasJumped = true
            switch scene {
            case .hit:
                freezeAtHit()
            case .away, .boss, .spent:
                landBoss()
            case .won:
                landBoss()
                for group in MoveGroup.allCases {
                    for _ in 0..<TowerTables.bossCells {
                        throwCharge(group)
                    }
                }
            case .skill, .off:
                break
            }
        }

        /// 等關主從上面掉下來，才丟得到牠。
        private func landBoss() {
            for _ in 0..<UITestSupport.towerJumpBeats where battle.isBossEntering {
                advance(at: now)
            }
        }

        /// 放一招，畫面停在打中那一格的後半（妖怪的反應已經到位）。點妖怪換下一門，十九門看完為止。
        func freezeAtSkill(_ key: MoveKey) async {
            await show.loadSkills([key])
            show.isStill = false
            card = nil
            show.stop()
            shownSkill = key
            let start = now
            show.appear(at: start, isBoss: false)
            let landedAt = start + show.cast(key, at: start, swing: swing)
            let blow = TowerBlow(key: key, cells: 1, isWeakness: false)
            show.showHit(blow, at: landedAt)
            let timing = TowerSkillArt.timing
            let hitFrame = Double(timing.frameMilliseconds[timing.hitFrame]) / 1000
            frozenAt = start + timing.hitSeconds + hitFrame * 0.9
        }

        /// 一拍一拍走到第一劍砍中，畫面停在砍到的那一格的中間。
        private func freezeAtHit() {
            show.isStill = false
            card = nil
            let start = now
            for beat in 0..<UITestSupport.towerJumpBeats {
                advance(at: start + Double(beat) * TowerTables.beatSeconds)
                if show.effects.isEmpty { continue }
                let hitFrame = swing.frameMilliseconds[swing.hitFrame]
                let half = Double(hitFrame) / 2 / 1000
                card = nil
                frozenAt = (show.swungAt ?? start) + swing.hitSeconds + half
                return
            }
        }
    }
#endif
