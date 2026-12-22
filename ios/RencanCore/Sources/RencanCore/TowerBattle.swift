import Foundation

// 開著妖怪廚房時的戰鬥，2026-12-22。一拍（0.1 秒）走一步，回報這一拍發生了什麼，畫面照著播。
// 小怪自動打，傷害與節奏跟離線結算（TowerEngine.settle）用同一張表。
// 關主只吃大招：玩家按一下丟一發（throwCharge），一發一格，打中弱點兩格；丟完了牠就躲起來。

/// 眼前的對手。
public struct TowerTarget: Equatable {
    public let code: String
    public let name: String
    /// 關主怕哪一排；小怪沒有弱點，是 nil。
    public let weakness: MoveGroup?
    public let isBoss: Bool
    /// 小怪滿血是多少；關主是 0，血看 TowerProgress.bossCells。
    public let maximumHealth: Double
}

/// 一拍裡發生的事，照先後排。
public enum TowerEvent: Equatable {
    /// 開始揮一劍。砍到要再等幾拍（TowerSwing.hitBeat），那時才有 strike。
    case swung
    /// 普通攻擊砍到了，或點妖怪的那一下。
    case strike(damage: Double, isTap: Bool)
    /// 打倒一隻小怪。
    case defeated(stones: Int)
    /// 丟了一發大招，打掉關主 cells 格。
    case thrown(MoveKey, cells: Int, isWeakness: Bool)
    /// 打贏關主。cleared 是打倒那一刻、還沒往上走的進度，bossHits 含最後一發。
    case bossDefeated(cleared: TowerProgress, stones: Int)
    /// 大招丟完，關主躲起來。血留著，下次接著打。
    case bossLeft
    /// 換下一個對手上場。
    case appeared
}

public struct TowerBattle: Equatable {
    public private(set) var progress: TowerProgress
    public private(set) var target: TowerTarget
    /// 眼前這隻小怪還剩多少血；關主是 0。
    public private(set) var health: Double
    /// 從打開畫面起打了幾拍，停下來不打的拍子不算。
    public private(set) var beat = 0
    /// 還要停幾拍（關主掉下來、關主躲起來、換下一隻）。
    public private(set) var pauseBeats = 0
    /// 這一劍揮到第幾拍；沒在揮是 nil。
    private var swingBeat: Int?
    /// 關主倒下、還沒換場時，打倒那一刻的進度。
    private var cleared: TowerProgress?

    public init(progress start: TowerProgress, force: TowerForce) {
        let clean = start.sanitized()
        progress = clean
        let first = TowerBattle.target(for: clean, force: force)
        target = first
        health = first.maximumHealth
        pauseBeats = first.isBoss ? TowerTables.entranceBeats : 0
    }

    /// 畫面該顯示的進度：關主剛倒下、還沒換場時是打倒前的，其餘等於 progress。
    public var shownProgress: TowerProgress { cleared ?? progress }

    /// 還剩幾成血（0 到 1）。
    public var healthFraction: Double {
        guard !target.isBoss else {
            return Double(shownProgress.bossCells) / Double(TowerTables.bossCells)
        }
        return max(0, min(1, health / target.maximumHealth))
    }

    /// 關主正從上面掉下來，還不能丟。
    public var isBossEntering: Bool {
        target.isBoss && pauseBeats > 0 && cleared == nil && progress.chargeTotal > 0
    }

    /// 走一拍。沒有小怪可打的時候不出新的一劍，揮到一半的會揮完。
    public mutating func advance(force: TowerForce, swing: TowerSwing) -> [TowerEvent] {
        if target.isBoss, pauseBeats == 0, progress.chargeTotal == 0 {
            pauseBeats = TowerTables.bossLeaveBeats
        }
        guard pauseBeats == 0 else {
            _ = swingOnce(force: force, swing: swing, canHit: false)
            pauseBeats -= 1
            return pauseBeats == 0 ? finishPause(force: force) : []
        }
        beat += 1
        guard !target.isBoss else {
            return swingOnce(force: force, swing: swing, canHit: false)
        }
        return swingOnce(force: force, swing: swing, canHit: true) + outcome()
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
            health -= damage
            events.append(.strike(damage: damage, isTap: false))
        }
        swingBeat = now + 1 < swing.beats ? now + 1 : nil
        return events
    }

    /// 停完了：掉下來的關主開打，躲起來的退場，倒下的換下一個。
    private mutating func finishPause(force: TowerForce) -> [TowerEvent] {
        guard target.isBoss, cleared == nil else { return [spawnNext(force: force)] }
        guard progress.chargeTotal == 0 else { return [] }
        return [.bossLeft, spawnNext(force: force)]
    }

    /// 點小怪多打一下。關主戰、停著不打的時候點了沒有作用。
    public mutating func tap(force: TowerForce) -> [TowerEvent] {
        guard !target.isBoss, pauseBeats == 0, health > 0 else { return [] }
        health -= force.tap
        let event = TowerEvent.strike(damage: force.tap, isTap: true)
        return [event] + outcome()
    }

    /// 對關主丟這一排的下一發。不是關主戰、正在掉下來、沒有招、關主已經倒了，都不會用掉招。
    public mutating func throwCharge(_ group: MoveGroup) -> [TowerEvent] {
        guard target.isBoss, pauseBeats == 0 else { return [] }
        let found = progress.charges.firstIndex { TowerMoves.group(of: $0) == group }
        guard let index = found, let move = TowerMoves.move(progress.charges[index]) else {
            return []
        }
        progress.charges.remove(at: index)
        progress.bossHits[move.key.rawValue, default: 0] += 1
        let isWeakness = group == target.weakness
        let power = isWeakness ? TowerTables.weaknessCells : 1
        let cells = min(power, progress.bossCells)
        progress.bossCells -= cells
        let thrown = TowerEvent.thrown(move.key, cells: cells, isWeakness: isWeakness)
        return progress.bossCells > 0 ? [thrown] : [thrown, defeatBoss()]
    }

    /// 打到一半換了擺設：只換靈石與擺設，打到哪不動。
    public mutating func adoptSpending(from other: TowerProgress) {
        progress.stones = other.stones
        progress.ownedDecor = other.ownedDecor
    }

    /// 打到一半 Siri 記了一筆：換成補發過的大招與帳本，打到哪不動。
    public mutating func adoptCharges(from other: TowerProgress) {
        progress.charges = other.charges
        progress.granted = other.granted
    }

    private mutating func defeatBoss() -> TowerEvent {
        let before = progress
        var run = TowerRun()
        TowerEngine.defeatBoss(&progress, run: &run)
        cleared = before
        pauseBeats = TowerTables.respawnBeats
        return .bossDefeated(cleared: before, stones: run.stones)
    }

    /// 這一下打完，小怪有沒有倒下。
    private mutating func outcome() -> [TowerEvent] {
        guard health <= target.maximumHealth * TowerForce.tolerance else { return [] }
        var run = TowerRun()
        health = 0
        pauseBeats = TowerTables.respawnBeats
        TowerEngine.defeatMonsters(&progress, run: &run, count: 1)
        return [.defeated(stones: run.stones)]
    }

    private mutating func spawnNext(force: TowerForce) -> TowerEvent {
        cleared = nil
        target = TowerBattle.target(for: progress, force: force)
        health = target.maximumHealth
        pauseBeats = target.isBoss ? TowerTables.entranceBeats : 0
        return .appeared
    }

    /// 小怪打夠了、手上又有大招，才輪到關主。
    private static func target(for progress: TowerProgress, force: TowerForce) -> TowerTarget {
        guard progress.isBossReady, progress.chargeTotal > 0 else {
            let monster = TowerEngine.monster(of: progress)
            let health = TowerTables.monsterHealth(
                floorIndex: progress.floorIndex, attack: force.attack
            )
            return TowerTarget(
                code: monster.code, name: monster.name, weakness: nil, isBoss: false,
                maximumHealth: health
            )
        }
        let zone = TowerTables.zones[TowerTables.clampedZone(progress.zone)]
        return TowerTarget(
            code: zone.bossCode, name: zone.bossName, weakness: progress.bossWeakness, isBoss: true,
            maximumHealth: 0
        )
    }
}
