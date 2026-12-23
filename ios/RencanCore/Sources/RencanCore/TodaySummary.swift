import Foundation

// 境界頁「今天」卡要的東西，一次算好（2026-12-23 多米定案介面重排）。畫面只排版，不自己算。
// 哪幾塊土能拔是 GardenEngine.beds 算的、大招與關主格數是 TowerProgress 記的，
// 這裡只挑出卡片三列要寫的那幾樣；三列都沒有，整張卡就不放。

/// 境界頁「今天」卡的三列：土裡可以拔的、還沒丟的大招、今天練了哪幾門。
public struct TodaySummary: Equatable {
    /// 土裡可以拔的有幾隻。
    public let ripeCount: Int
    /// 可以拔的那幾隻是練哪幾排長的，舊的在前，同一排只列一次。
    public let ripeGroups: [MoveGroup]
    /// 可以拔的全是昨天練的。前幾天的還沒拔就不是，卡片上不寫「昨天」。
    public let isRipeFromYesterday: Bool
    /// 還沒丟的大招有幾發；存檔裡不認得的不算，戰場上本來就丟不出去。
    public let chargeCount: Int
    /// 眼前這隻關主還剩幾格。
    public let bossCellsLeft: Int
    /// 今天練了哪幾門，照記的先後；同一門記兩筆只算一門。
    public let moves: [Move]

    public var hasRipe: Bool { ripeCount >= 1 }
    public var hasCharges: Bool { chargeCount >= 1 }
    public var hasLifts: Bool { !moves.isEmpty }
    public var isEmpty: Bool { !hasRipe && !hasCharges && !hasLifts }

    /// beds 是 GardenEngine.beds 給的（還不能拔的也在裡面）；lifts 只看日期是 today 的。
    public init(beds: [GardenBed], progress: TowerProgress, lifts: [LiftEntry], today: String) {
        let ripe = beds.filter(\.isRipe)
        ripeCount = ripe.count
        ripeGroups = TodaySummary.firstSeen(ripe.map(\.group))
        let isAllYesterday = ripe.allSatisfy { TowerCharges.daysAgo($0.day, from: today) == 1 }
        isRipeFromYesterday = !ripe.isEmpty && isAllYesterday
        let clean = progress.sanitized()
        chargeCount = clean.chargeTotal
        bossCellsLeft = clean.bossCells
        let keys = TodaySummary.firstSeen(lifts.filter { $0.date == today }.map(\.move))
        moves = keys.compactMap { TowerMoves.move($0.rawValue) }
    }

    /// 重複的只留第一次出現的那個，順序不變。
    private static func firstSeen<Value: Hashable>(_ values: [Value]) -> [Value] {
        var seen = Set<Value>()
        return values.filter { seen.insert($0).inserted }
    }
}
