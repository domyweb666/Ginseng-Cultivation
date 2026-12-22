import Foundation

// 戰場畫面要的東西，一次算好（2026-12-23 拿掉換擺設）。畫面只排版，不自己算。
// 打關主的算法在 Tower.swift 與 TowerBattle.swift；這裡是大招圓鈕、打贏的卡。

/// 畫面底下的一顆圓鈕，一排一顆。
public struct TowerSlot: Equatable {
    public let group: MoveGroup
    /// 下一發是哪一門；沒有招是 nil。
    public let next: Move?
    /// 還有幾發。
    public let count: Int
    /// 眼前這隻關主怕這一排。
    public let isWeakness: Bool
}

public enum TowerReporter {
    /// 四顆圓鈕，照腿、推、拉、居家排。
    public static func slots(_ progress: TowerProgress) -> [TowerSlot] {
        MoveGroup.allCases.map { group in
            let own = progress.charges.compactMap(TowerMoves.move).filter { $0.group == group }
            return TowerSlot(
                group: group, next: own.first, count: own.count,
                isWeakness: group == progress.bossWeakness
            )
        }
    }

    /// 這隻關主是哪幾門打的、各幾發，照 Tables.moves 的順序。
    public static func hits(_ progress: TowerProgress) -> [(move: Move, count: Int)] {
        Tables.moves.compactMap { move in
            guard let count = progress.bossHits[move.key.rawValue], count > 0 else { return nil }
            return (move: move, count: count)
        }
    }
}
