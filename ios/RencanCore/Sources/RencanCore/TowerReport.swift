import Foundation

// 妖怪廚房畫面要的東西，一次算好（2026-12-22 改版）。畫面只排版，不自己算。
// 打怪的算法在 Tower.swift 與 TowerBattle.swift；這裡是大招圓鈕、打贏的卡、換擺設。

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

/// 換擺設的結果。
public enum TowerPurchase: Equatable {
    case bought(TowerProgress)
    case alreadyOwned
    /// 靈石不夠，還差幾顆。
    case notEnough(missing: Int)
    case unknown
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

    /// 用靈石換一件擺設。只扣靈石、記下換到了，不碰其他進度。
    public static func buy(_ code: String, progress: TowerProgress) -> TowerPurchase {
        guard let item = TowerTables.decor.first(where: { $0.code == code }) else {
            return .unknown
        }
        guard !progress.ownedDecor.contains(code) else { return .alreadyOwned }
        guard progress.stones >= item.price else {
            return .notEnough(missing: item.price - progress.stones)
        }
        var next = progress
        next.stones -= item.price
        next.ownedDecor.append(code)
        return .bought(next)
    }
}
