import Foundation

// 開著妖怪廚房時的戰鬥，2026-12-22。一拍（0.1 秒）走一步，回報這一拍發生了什麼，畫面照著播。
// 傷害、隻數、限時都在這裡，畫面不自己算。跟離線結算（TowerEngine.settle）用同一張表、
// 同一套打贏打輸的規則，所以離線打得贏的關主，開著看也一定打得贏。

/// 眼前的對手。
public struct TowerTarget: Equatable {
    public let code: String
    public let name: String
    /// 怕哪一排；關主沒有弱點，是 nil。
    public let weakness: MoveGroup?
    public let isBoss: Bool
    public let maximumHealth: Double
}

/// 一拍裡發生的事，照先後排。
public enum TowerEvent: Equatable {
    /// 開始揮一劍。砍到要再等幾拍（TowerSwing.hitBeat），那時才有 strike。
    case swung
    /// 普通攻擊砍到了，或點妖怪的那一下。
    case strike(damage: Double, isTap: Bool)
    /// 放了一招。
    case skill(MoveGroup, damage: Double)
    /// 打倒一隻小怪。
    case defeated(stones: Int)
    /// 打贏關主。cleared 是剛打完的那一層。
    case bossDefeated(cleared: TowerProgress, stones: Int)
    /// 時間到，關主跑掉，還剩幾成血（0 到 1）。
    case bossEscaped(TowerTarget, healthLeft: Double)
    /// 換下一個對手上場。
    case appeared
}

public struct TowerBattle: Equatable {
    public private(set) var progress: TowerProgress
    public private(set) var target: TowerTarget
    /// 眼前這一隻還剩多少血。
    public private(set) var health: Double
    /// 關主戰還剩幾拍；打小怪時是滿的。
    public private(set) var bossBeatsLeft = TowerTables.bossBeats
    /// 從打開畫面起打了幾拍；四招的冷卻從這裡算，停下來不打的拍子不算。
    public private(set) var beat = 0
    /// 還要停幾拍不打（關主掉下來、換下一隻）。
    public private(set) var pauseBeats = 0
    /// 這一劍揮到第幾拍；沒在揮是 nil。
    private var swingBeat: Int?

    public init(progress start: TowerProgress, force: TowerForce) {
        var clean = start.sanitized()
        TowerEngine.startOverIfBossStaysAway(&clean, force: force)
        progress = clean
        let first = TowerBattle.target(for: clean, isBoss: TowerBattle.isBossTurn(clean))
        target = first
        health = first.maximumHealth
        pauseBeats = first.isBoss ? TowerTables.entranceBeats : 0
    }

    /// 還剩幾成血（0 到 1）。
    public var healthFraction: Double {
        max(0, min(1, health / target.maximumHealth))
    }

    /// 關主正從上面掉下來，還沒開打。
    public var isBossEntering: Bool { target.isBoss && pauseBeats > 0 && health > 0 }

    public var bossSecondsLeft: Double { Double(bossBeatsLeft) * TowerTables.beatSeconds }

    /// 這一招的冷卻走了幾成（0 到 1）；剛放完是 0。
    public func cooldownFraction(_ group: MoveGroup) -> Double {
        guard let period = TowerTables.cooldownBeats[group], period > 0 else { return 0 }
        return Double(beat % period) / Double(period)
    }

    /// 這一排已經放過幾次（含剛放完的這一次）。輪到哪一門功法用它算（TowerMoves.next）。
    public func casts(_ group: MoveGroup) -> Int {
        guard let period = TowerTables.cooldownBeats[group], period > 0 else { return 0 }
        return beat / period
    }

    /// 走一拍。妖怪剛倒下、關主還在掉下來的時候不出新的一劍，揮到一半的會揮完。
    public mutating func advance(force: TowerForce, swing: TowerSwing) -> [TowerEvent] {
        guard pauseBeats == 0 else {
            _ = swingOnce(force: force, swing: swing, canHit: false)
            pauseBeats -= 1
            return pauseBeats == 0 && health <= 0 ? [spawnNext()] : []
        }
        beat += 1
        var events = swingOnce(force: force, swing: swing, canHit: true)
        for group in MoveGroup.allCases where isReady(group, force: force) {
            let damage = force.skillDamage(group, against: target.weakness)
            events.append(hit(damage, as: .skill(group, damage: damage)))
        }
        if target.isBoss {
            bossBeatsLeft -= 1
            if let last = lastStrike(force: force, swing: swing) {
                events.append(last)
            }
        }
        return events + outcome(force: force)
    }

    /// 劍走一拍：該出劍就出劍，走到砍到的那一拍就扣血。
    private mutating func swingOnce(
        force: TowerForce, swing: TowerSwing, canHit: Bool
    ) -> [TowerEvent] {
        guard swingBeat != nil || canHit else { return [] }
        var events: [TowerEvent] = swingBeat == nil ? [.swung] : []
        let now = swingBeat ?? 0
        if canHit, now == swing.hitBeat {
            let damage = force.strike(swing)
            events.append(hit(damage, as: .strike(damage: damage, isTap: false)))
        }
        swingBeat = now + 1 < swing.beats ? now + 1 : nil
        return events
    }

    /// 限時的最後一拍。揮一劍的秒數除不盡 30 秒時，最後那半劍會差一點點；每秒傷害明明夠的，
    /// 這一拍補上，才不會離線打得贏、開著看反而打不贏。
    private mutating func lastStrike(force: TowerForce, swing: TowerSwing) -> TowerEvent? {
        guard bossBeatsLeft <= 0, health > 0 else { return nil }
        guard force.canBeatBoss(floorIndex: progress.floorIndex) else { return nil }
        let damage = max(health, force.strike(swing))
        return hit(damage, as: .strike(damage: damage, isTap: false))
    }

    /// 點妖怪多打一下。停著不打的時候點了沒有作用。
    public mutating func tap(force: TowerForce) -> [TowerEvent] {
        guard pauseBeats == 0, health > 0 else { return [] }
        let event = hit(force.tap, as: .strike(damage: force.tap, isTap: true))
        return [event] + outcome(force: force)
    }

    /// 按了「再打一次關主」：現在就叫牠出來。
    public mutating func callBoss() -> [TowerEvent] {
        guard !target.isBoss else { return [] }
        progress.killsInFloor = TowerTables.killsPerFloor
        return [spawnNext()]
    }

    /// 打到一半升了招式或換了擺設：只換靈石、級數、擺設，打到哪不動。
    public mutating func adoptSpending(from other: TowerProgress) {
        progress.stones = other.stones
        progress.skillLevels = other.skillLevels
        progress.ownedDecor = other.ownedDecor
    }

    private func isReady(_ group: MoveGroup, force: TowerForce) -> Bool {
        guard let level = force.levels[group], level > 0 else { return false }
        guard let period = TowerTables.cooldownBeats[group] else { return false }
        return beat % period == 0
    }

    private mutating func hit(_ damage: Double, as event: TowerEvent) -> TowerEvent {
        health -= damage
        return event
    }

    /// 這一下打完，有沒有人倒下、時間到了沒。
    private mutating func outcome(force: TowerForce) -> [TowerEvent] {
        var run = TowerRun()
        // 比判斷打不打得贏的誤差再寬一倍，兩邊才不會一個說贏、一個差一點點沒打完
        if health <= target.maximumHealth * TowerForce.tolerance * 2 {
            health = 0
            pauseBeats = TowerTables.respawnBeats
            guard target.isBoss else {
                TowerEngine.defeatMonster(&progress, run: &run)
                TowerEngine.startOverIfBossStaysAway(&progress, force: force)
                return [.defeated(stones: run.stones)]
            }
            let cleared = progress
            TowerEngine.defeatBoss(&progress, run: &run)
            return [.bossDefeated(cleared: cleared, stones: run.stones)]
        }
        guard target.isBoss, bossBeatsLeft <= 0 else { return [] }
        let escaped = TowerEvent.bossEscaped(target, healthLeft: healthFraction)
        TowerEngine.loseToBoss(&progress)
        return [escaped, spawnNext()]
    }

    private mutating func spawnNext() -> TowerEvent {
        target = TowerBattle.target(for: progress, isBoss: TowerBattle.isBossTurn(progress))
        health = target.maximumHealth
        bossBeatsLeft = TowerTables.bossBeats
        pauseBeats = target.isBoss ? TowerTables.entranceBeats : 0
        return .appeared
    }

    private static func isBossTurn(_ progress: TowerProgress) -> Bool {
        progress.killsInFloor >= TowerTables.killsPerFloor
    }

    private static func target(for progress: TowerProgress, isBoss: Bool) -> TowerTarget {
        let index = progress.floorIndex
        guard isBoss else {
            let monster = TowerEngine.monster(of: progress)
            return TowerTarget(
                code: monster.code, name: monster.name, weakness: monster.weakness, isBoss: false,
                maximumHealth: TowerTables.monsterHealth(floorIndex: index)
            )
        }
        let zone = TowerTables.zones[progress.zone]
        return TowerTarget(
            code: zone.bossCode, name: zone.bossName, weakness: nil, isBoss: true,
            maximumHealth: TowerTables.bossHealth(floorIndex: index)
        )
    }
}
