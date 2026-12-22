import Foundation

// 開著戰場時的戰鬥，2026-12-23 改成只有關主。一拍（0.1 秒）走一步，回報這一拍發生了什麼，畫面照著播。
// 關主只吃大招：玩家按一下丟一發（throwCharge），一發一格，打中弱點兩格。
// 大招丟完牠還站在那裡，血留著，下次練完接著打。

/// 眼前的關主。
public struct TowerTarget: Equatable {
    public let code: String
    public let name: String
    /// 牠怕哪一排。
    public let weakness: MoveGroup
}

/// 發生的事，照先後排。
public enum TowerEvent: Equatable {
    /// 丟了一發大招，打掉關主 cells 格。
    case thrown(MoveKey, cells: Int, isWeakness: Bool)
    /// 打贏關主。cleared 是打倒那一刻、還沒往上走的進度，bossHits 含最後一發。
    case bossDefeated(cleared: TowerProgress, reward: TowerReward)
    /// 換下一隻關主上場。
    case appeared
}

public struct TowerBattle: Equatable {
    public private(set) var progress: TowerProgress
    public private(set) var target: TowerTarget
    /// 從打開畫面起走了幾拍，停下來的拍子不算。
    public private(set) var beat = 0
    /// 還要停幾拍（關主掉下來、換下一隻）。
    public private(set) var pauseBeats = TowerTables.entranceBeats
    /// 關主倒下、還沒換場時，打倒那一刻的進度。
    private var cleared: TowerProgress?

    public init(progress start: TowerProgress) {
        let clean = start.sanitized()
        progress = clean
        target = TowerBattle.target(for: clean)
    }

    /// 畫面該顯示的進度：關主剛倒下、還沒換場時是打倒前的，其餘等於 progress。
    public var shownProgress: TowerProgress { cleared ?? progress }

    /// 關主正從上面掉下來，還不能丟。
    public var isBossEntering: Bool { pauseBeats > 0 && cleared == nil }

    /// 走一拍。
    public mutating func advance() -> [TowerEvent] {
        guard pauseBeats == 0 else {
            pauseBeats -= 1
            return pauseBeats == 0 ? finishPause() : []
        }
        beat += 1
        return []
    }

    /// 停完了：掉下來的關主開打，倒下的換下一隻。
    private mutating func finishPause() -> [TowerEvent] {
        guard cleared != nil else { return [] }
        cleared = nil
        target = TowerBattle.target(for: progress)
        pauseBeats = TowerTables.entranceBeats
        return [.appeared]
    }

    /// 對關主丟這一排的下一發。正在掉下來、沒有招、關主已經倒了，都不會用掉招。
    public mutating func throwCharge(_ group: MoveGroup) -> [TowerEvent] {
        guard pauseBeats == 0 else { return [] }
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

    /// 打到一半 Siri 記了一筆：換成補發過的大招與帳本，打到哪不動。
    public mutating func adoptCharges(from other: TowerProgress) {
        progress.charges = other.charges
        progress.granted = other.granted
    }

    private mutating func defeatBoss() -> TowerEvent {
        let before = progress
        let reward = TowerEngine.defeatBoss(&progress)
        cleared = before
        pauseBeats = TowerTables.respawnBeats
        return .bossDefeated(cleared: before, reward: reward)
    }

    private static func target(for progress: TowerProgress) -> TowerTarget {
        let zone = TowerTables.zones[TowerTables.clampedZone(progress.zone)]
        return TowerTarget(
            code: zone.bossCode, name: zone.bossName, weakness: progress.bossWeakness
        )
    }
}
