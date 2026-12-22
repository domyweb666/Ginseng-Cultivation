import Foundation
import Observation
import RencanCore

/// 節奏，照介面稿。
private enum Metrics {
    /// 離開不到這麼久（控制中心拉下來、看一眼訊息）就接著打，關主不用重新登場
    static let shortLeaveSeconds: Double = 60
    /// 連按時大招一發一發丟，每發隔多久
    static let throwGap: Double = 0.3
    /// 關主倒下到出卡：等牠飛走，再停一下
    static let wonCardDelay: Double = 1.05
}

/// 開著的戰場（2026-12-22，12-23 起只剩關主）：每 0.1 秒叫 RencanCore 的 TowerBattle 走一拍
/// （關主掉下來、換下一隻），丟大招時把發生的事交給 TowerShow 播。打掉幾格、輸贏這裡都不算。
/// 大招按下去就算好、就交給 TowerCenter 存，畫面再排隊一發一發播；播完之前戰鬥先不往下走，
/// 中途離開也不會少。
@MainActor
@Observable
final class TowerStage {
    private(set) var battle: TowerBattle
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

    private let towers: TowerCenter
    private var leftAt: Double?
    /// UI 測試停在哪一門的特效；平常是 nil。
    private(set) var shownSkill: MoveKey?
    /// 只給 UI 測試的 jump(to:) 用
    private var hasJumped = false

    init(digest: Digest, towers: TowerCenter) {
        self.digest = digest
        self.towers = towers
        battle = TowerBattle(progress: towers.progress)
    }

    private var now: Double { Date().timeIntervalSinceReferenceDate }
    /// 這一境揮一劍的節奏：揮多久、什麼時候砍到。
    var swing: TowerSwing { TowerSwing.forRealm(digest.realm?.standing.realmIndex) }
    /// 血條上關主還剩幾格。
    var shownCells: Int { battle.shownProgress.bossCells + heldCells }
    /// 眼前這一隻已經倒下。
    var isMonsterDown: Bool { shownCells <= 0 }

    // MARK: 開始與離開

    /// 戰場出現或回到前景。
    func resume() {
        guard !isRunning else { return }
        isRunning = true
        let away = leftAt.map { now - $0 }
        towers.beginWatching(digest: digest)
        if let away, away < Metrics.shortLeaveSeconds {
            battle.adoptCharges(from: towers.progress)
        } else {
            battle = TowerBattle(progress: towers.progress)
            show.appear(at: now)
        }
    }

    /// 收起來、進背景、去睡覺。
    func suspend() {
        guard isRunning else { return }
        isRunning = false
        leftAt = now
        finishThrows()
        towers.endWatching(battle.progress)
    }

    /// 還沒播完的大招不播了，血與招丟的時候就算好存好；關主倒了的話直接出卡。
    func finishThrows() {
        playing?.cancel()
        playing = nil
        show.stop()
        if let won = queue.compactMap(\.won).last {
            show.fall(at: now)
            card = won
        }
        queue = []
        early = []
        heldCells = 0
    }

    /// 資料變了。戰場開著時 Siri 也能記一筆，多拿到的大招要補進正在打的這一場。
    func update(digest latest: Digest) {
        digest = latest
        guard isRunning, towers.collectCharges(digest: latest) > 0 else { return }
        battle.adoptCharges(from: towers.progress)
    }

    // MARK: 打

    /// 照拍子一直走，直到畫面收起來（工作被取消）。用固定的時間點排下一拍，睡過頭不會越拖越慢；
    /// 卡住太久就從現在重新排，不一口氣補走。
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
        if battle.advance().contains(.appeared) {
            show.appear(at: time)
        }
        guard !early.isEmpty, !battle.isBossEntering else { return }
        let groups = early
        early = []
        for group in groups {
            throwCharge(group)
        }
    }

    func closeCard() {
        card = nil
    }

    // MARK: 丟大招

    /// 丟這一排的下一發。關主還在掉下來就先記著，落地馬上丟；沒有招、關主已經倒了就什麼都不做。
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
            case .bossDefeated(let cleared, let reward):
                thrown?.won = TowerCard(cleared: cleared, reward: reward)
            case .appeared:
                // 只有走拍子才會有，在 advance 處理
                break
            }
        }
        guard let blow = thrown else { return }
        heldCells += blow.cells
        queue.append(blow)
        towers.keep(battle.progress)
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
        /// UI 測試用：不等時間，關主直接落地；-rencanTower won 再一口氣把牠打倒。只跳一次。
        /// 停在打中那一格的兩種（hit、skill）要等圖讀完，在 TowerScreen.loadArt 叫。
        func jump(to scene: UITestSupport.TowerScene?) {
            guard !hasJumped else { return }
            hasJumped = true
            for _ in 0..<UITestSupport.towerJumpBeats where battle.isBossEntering {
                advance(at: now)
            }
            guard scene == .won else { return }
            for group in MoveGroup.allCases {
                for _ in 0..<TowerTables.bossCells {
                    throwCharge(group)
                }
            }
        }

        /// 放一招，畫面停在特效打中那一格的後半（妖怪的反應已經到位）。點妖怪換下一門，十九門看完為止。
        func freezeAtSkill(_ key: MoveKey) async {
            let landedAt = await cast(key)
            shownSkill = key
            let timing = TowerSkillArt.timing
            let hitFrame = Double(timing.frameMilliseconds[timing.hitFrame]) / 1000
            frozenAt = landedAt + hitFrame * 0.9
        }

        /// 放一招，畫面停在主角打到的那一格的中間，看六境的動畫。
        func freezeAtHit() async {
            let landedAt = await cast(MoveKey.allCases[0])
            let hitFrame = Double(swing.frameMilliseconds[swing.hitFrame]) / 1000
            frozenAt = landedAt + hitFrame / 2
        }

        /// 關主站好、放一招，回傳什麼時候打中。不動進度，血格不會少。
        private func cast(_ key: MoveKey) async -> Double {
            await show.loadSkills([key])
            show.isStill = false
            card = nil
            show.stop()
            let start = now
            show.appear(at: start - TowerMotion.dropSeconds)
            let landedAt = start + show.cast(key, at: start, swing: swing)
            show.showHit(TowerBlow(key: key, cells: 1, isWeakness: false), at: landedAt)
            return landedAt
        }
    }
#endif
