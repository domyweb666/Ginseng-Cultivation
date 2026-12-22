import Foundation

// 妖怪廚房的存檔，2026-12-22 改成「練幾組，就有幾發大招」。只會往前走，沒有輸。
// 存檔是外面進來的東西，用之前先過 sanitized()。

/// 存下來的進度。
public struct TowerProgress: Equatable, Codable {
    /// 第幾輪，從 0 起：六區打完接下一輪，同樣六區。
    public var round = 0
    /// 現在在第幾區，從 0 起。
    public var zone = 0
    /// 這一區的第幾層，從 0 起。
    public var floor = 0
    /// 這一層打倒幾隻了，數到 TowerTables.killsPerFloor 就停，關主在等。
    public var killsInFloor = 0
    /// 這一層的關主剩幾格血。不會補回去。
    public var bossCells = TowerTables.bossCells
    /// 還沒丟的大招，記的是哪一門功法（MoveKey 的 rawValue），先拿到的先丟。
    public var charges: [String] = []
    /// 這隻關主被哪幾門打了幾發，打贏的卡要列。
    public var bossHits: [String: Int] = [:]
    /// 哪一天的哪一門已經發過幾發，改組數、刪掉重記才不會重複發。只留最近幾天。
    public var granted: [String: [String: Int]] = [:]
    public var stones = 0
    public var totalKills = 0
    /// 圖鑑：打倒過的小怪與關主的代號，照打倒的先後。
    public var seenCodes: [String] = []
    /// 換到的擺設代號，照換的先後。
    public var ownedDecor: [String] = []
    /// 上次結算的時間（1970 年起的秒數）；還沒開始是 nil。
    public var lastSettledAt: Double?

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case round, zone, floor, killsInFloor, bossCells, charges, bossHits, granted
        case stones, totalKills, seenCodes, ownedDecor, lastSettledAt
    }

    /// 1.2（56）存檔裡才有的欄位：每一排升到幾級。
    private enum OldKeys: String, CodingKey {
        case skillLevels
    }

    /// 新欄位在舊存檔裡沒有，一律可以缺。沒有 round 的是 1.2（55）以前慢速爬塔的存檔：
    /// 靈石、擺設、圖鑑、第幾區照舊；那時一層打 45 分鐘，跟現在的層不是同一種東西，從那一區第一層開始。
    /// 1.2（56）升招式花掉的靈石全數退回；存回去就沒有那個欄位了，所以只退一次。
    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        zone = try box.decodeIfPresent(Int.self, forKey: .zone) ?? 0
        stones = try box.decodeIfPresent(Int.self, forKey: .stones) ?? 0
        totalKills = try box.decodeIfPresent(Int.self, forKey: .totalKills) ?? 0
        seenCodes = try box.decodeIfPresent([String].self, forKey: .seenCodes) ?? []
        ownedDecor = try box.decodeIfPresent([String].self, forKey: .ownedDecor) ?? []
        lastSettledAt = try box.decodeIfPresent(Double.self, forKey: .lastSettledAt)
        guard let savedRound = try box.decodeIfPresent(Int.self, forKey: .round) else { return }
        round = savedRound
        floor = try box.decodeIfPresent(Int.self, forKey: .floor) ?? 0
        killsInFloor = try box.decodeIfPresent(Int.self, forKey: .killsInFloor) ?? 0
        try decodeCharges(from: box)
        let oldBox = try decoder.container(keyedBy: OldKeys.self)
        let levels = try oldBox.decodeIfPresent([String: Int].self, forKey: .skillLevels) ?? [:]
        refund(levels)
    }

    private mutating func decodeCharges(from box: KeyedDecodingContainer<CodingKeys>) throws {
        let cells = try box.decodeIfPresent(Int.self, forKey: .bossCells)
        bossCells = cells ?? TowerTables.bossCells
        charges = try box.decodeIfPresent([String].self, forKey: .charges) ?? []
        bossHits = try box.decodeIfPresent([String: Int].self, forKey: .bossHits) ?? [:]
        granted = try box.decodeIfPresent([String: [String: Int]].self, forKey: .granted) ?? [:]
    }

    private mutating func refund(_ levels: [String: Int]) {
        // 先夾再加，壞掉的數字才不會加到爆掉
        stones = TowerProgress.clampedCount(stones)
        for group in MoveGroup.allCases {
            stones += TowerTables.upgradeRefund(level: levels[group.rawValue] ?? 1)
        }
    }

    /// 從頭數下來是第幾層，小怪的血與關主的弱點照這個算。
    public var floorIndex: Int {
        (round * TowerTables.zoneCount + zone) * TowerTables.floorsPerZone + floor
    }

    /// 這一層的小怪打夠了，關主在等。
    public var isBossReady: Bool { killsInFloor >= TowerTables.killsPerFloor }

    /// 這一層的關主怕哪一排。
    public var bossWeakness: MoveGroup { TowerTables.bossWeakness(floorIndex: floorIndex) }

    public var chargeTotal: Int { charges.count }

    /// 這一排還有幾發。
    public func chargeCount(_ group: MoveGroup) -> Int {
        charges.filter { TowerMoves.group(of: $0) == group }.count
    }

    /// 壞掉的存檔最多當成這麼多，數字才不會大到算不出來。
    private static let maximumRound = 20
    private static let maximumCount = 1_000_000_000_000
    private static let maximumCharges = 999

    private static func clampedCount(_ count: Int) -> Int {
        max(0, min(maximumCount, count))
    }

    /// 先夾回合理範圍，壞掉的數字才不會讓結算查表出界或加到爆掉。
    func sanitized() -> TowerProgress {
        var clean = self
        clean.round = max(0, min(TowerProgress.maximumRound, round))
        clean.zone = TowerTables.clampedZone(zone)
        clean.floor = max(0, min(TowerTables.floorsPerZone - 1, floor))
        clean.killsInFloor = max(0, min(TowerTables.killsPerFloor, killsInFloor))
        clean.bossCells = max(1, min(TowerTables.bossCells, bossCells))
        let known = charges.filter { TowerMoves.group(of: $0) != nil }
        clean.charges = Array(known.prefix(TowerProgress.maximumCharges))
        clean.bossHits = TowerProgress.knownCounts(bossHits, most: TowerTables.bossCells)
        clean.granted = granted.mapValues { counts in
            TowerProgress.knownCounts(counts, most: TowerTables.dailyCharges)
        }
        clean.stones = TowerProgress.clampedCount(stones)
        clean.totalKills = TowerProgress.clampedCount(totalKills)
        if let last = lastSettledAt, !last.isFinite {
            clean.lastSettledAt = nil
        }
        return clean
    }

    /// 只留認得的功法，次數夾在 0 到 most。
    private static func knownCounts(_ counts: [String: Int], most: Int) -> [String: Int] {
        counts.filter { TowerMoves.group(of: $0.key) != nil }.mapValues { max(0, min(most, $0)) }
    }
}
