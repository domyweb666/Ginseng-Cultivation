import Foundation

// 園子的規則，2026-12-23 多米定的：有記修煉的那一天，土裡就會長一隻，隔天早上 5 點以後可以拔。
// 哪一天該長全部從修煉紀錄算，只記拔過哪幾天，所以改組數、刪掉重記、復原、Siri、匯入、
// 飛過換日線都不會重複長。長哪一隻用日期當種子，同樣的進度、同一天，結果一定一樣。

/// 拔出來的一隻。
public struct GardenSprout: Equatable, Codable {
    /// 哪一天練的。
    public let day: String
    public let group: MoveGroup
    public let slot: Int
    public let soil: Int
    public let face: Int
    public let isGold: Bool
    /// 偷睡的小怪代號（m11…）；有值時 slot、face 不看。
    public let monster: String?
    /// 這一隻讓那一種長了幾年；還沒拔、或年份出來以前拔的是 nil。
    public let years: Int?

    public init(
        day: String, group: MoveGroup, slot: Int, soil: Int, face: Int, isGold: Bool = false,
        monster: String? = nil, years: Int? = nil
    ) {
        self.day = day
        self.group = group
        self.slot = slot
        self.soil = soil
        self.face = face
        self.isGold = isGold
        self.monster = monster
        self.years = years
    }

    /// 壞掉的數字夾回來，不認得的小怪當成一般的。整隻丟掉的話，那一天會再長一次。
    func sanitized() -> GardenSprout {
        let known = monster.flatMap { GardenTables.monsterName($0) == nil ? nil : $0 }
        return GardenSprout(
            day: day, group: group, slot: GardenTables.clampedSlot(slot),
            soil: GardenTables.clampedSoil(soil), face: GardenTables.clampedFace(face),
            isGold: isGold, monster: known,
            years: years.map { max(0, min(GardenTables.maximumYears, $0)) }
        )
    }

    /// 是這塊土的這種身形；小怪不算。
    func isKind(_ kind: GardenKind, soil index: Int) -> Bool {
        monster == nil && soil == index && group == kind.group && slot == kind.slot
    }
}

/// 存檔要記哪一排，存的是 rawValue。
extension MoveGroup: Codable {}

/// 土裡有一隻還沒拔的那一天。
public struct GardenBed: Equatable {
    public let day: String
    /// 那天練最多組的那一排。
    public let group: MoveGroup
    public let soil: Int
    /// 可以拔了。
    public let isRipe: Bool
    /// 那天有一門破了自己的紀錄，長出來一定是金的。
    public let isRecord: Bool
    /// 這次拔會一起算的量測是哪一天；沒有是 nil。
    public let measuredDay: String?

    public init(
        day: String, group: MoveGroup, soil: Int, isRipe: Bool, isRecord: Bool = false,
        measuredDay: String? = nil
    ) {
        self.day = day
        self.group = group
        self.soil = soil
        self.isRipe = isRipe
        self.isRecord = isRecord
        self.measuredDay = measuredDay
    }
}

public struct GardenHarvest: Equatable {
    public let sprout: GardenSprout
    /// 這種（土＋身形）第一次拔到；小怪永遠是 false。
    public let isNew: Bool
    /// 那天破了紀錄，所以是金的。
    public let isRecord: Bool
    /// 太久沒拿到新的土，這一隻順便帶出來的那一種；多半是 nil。
    public let giftSoil: GardenSoil?
    /// 那一種長到幾年了；小怪是 nil。
    public let growth: GardenGrowth?
}

/// 換土時的一個選項。
public struct GardenSoilOption: Equatable {
    public let soil: GardenSoil
    /// 這塊土、這一排已經拔到幾種，滿分 3。
    public let found: Int
}

/// 圖鑑的一格：這塊土的這種身形拔過幾隻。
public struct GardenDexRow: Equatable {
    public let kind: GardenKind
    public let count: Int
}

public enum GardenEngine {
    /// 還沒拔的，舊的在前；今天的也列，只是還不能拔。today 是壞日期時一塊都沒有。
    public static func beds(
        _ progress: TowerProgress, lifts: [LiftEntry], measurements: [MeasurementEntry],
        today: String, hour: Int
    ) -> [GardenBed] {
        let weights = MeasurementsByDate(measurements)
        let clean = progress.sanitized()
        let pickedDays = Set(clean.picked.map(\.day))
        let measuredDay = countedMeasurement(clean, measurements: measurements, today: today)
        let byDay = Dictionary(grouping: lifts, by: \.date)
            .filter { !pickedDays.contains($0.key) }
        return byDay.sorted { $0.key < $1.key }.compactMap { day, entries in
            guard let age = TowerCharges.daysAgo(day, from: today),
                (0..<GardenTables.keepDays).contains(age)
            else { return nil }
            let group = mainGroup(entries)
            return GardenBed(
                day: day, group: group, soil: soil(clean, day: day, group: group),
                isRipe: age > 1 || (age == 1 && hour >= GardenTables.ripeHour),
                isRecord: Judgement.isRecordDay(day, lifts: lifts, byDate: weights),
                measuredDay: measuredDay
            )
        }
    }

    /// 土裡睡的是哪一隻。骰子每次都照同樣的順序丟滿，前面中了什麼不會影響後面。
    public static func preview(_ progress: TowerProgress, bed: GardenBed) -> GardenSprout {
        let clean = progress.sanitized()
        var dice = GardenDice(seed: bed.day)
        let isLucky = dice.roll(GardenTables.fullPercent) < GardenTables.goldPercent
        let isGold = bed.isRecord || isLucky
        let isSneaky = dice.roll(GardenTables.fullPercent) < GardenTables.monsterPercent
        let monsters = reachedMonsters(clean)
        let monster = monsters[dice.roll(monsters.count)].code
        let wantsMissing = dice.roll(GardenTables.fullPercent) < GardenTables.missingPercent
        let soil = max(0, min(bed.soil, soilCount(clean) - 1))
        let slots = Array(0..<GardenTables.kindsPerGroup)
        let missing = GardenTables.kinds(of: bed.group)
            .filter { !isFound(clean, kind: $0, soil: soil) }.map(\.slot)
        // 都拔過了就長最快滿一百年的那種，園子裡寫的「再幾年」才算數
        let wanted = missing.isEmpty ? [closestSlot(clean, group: bed.group)] : missing
        let choices = wantsMissing ? wanted : slots
        let slot = choices[dice.roll(choices.count)]
        let face = dice.roll(GardenTables.faceCount)
        let picks = clean.picked.count
        let isDue = picks == GardenTables.picksBeforeMonster
        let isMonster = isDue || (picks > GardenTables.picksBeforeMonster && isSneaky)
        return GardenSprout(
            day: bed.day, group: bed.group, slot: slot, soil: soil, face: face, isGold: isGold,
            monster: isMonster && !isGold ? monster : nil
        ).sanitized()
    }

    /// 拔出來，拿到的一定是 preview 那一隻。還不能拔、那天拔過了是 nil，什麼都不動。
    public static func pick(_ progress: inout TowerProgress, bed: GardenBed) -> GardenHarvest? {
        guard bed.isRipe, !progress.picked.contains(where: { $0.day == bed.day }) else {
            return nil
        }
        var next = progress.sanitized()
        let sprout = preview(next, bed: bed)
        let kind = GardenTables.kinds(of: sprout.group)[sprout.slot]
        let isNew = sprout.monster == nil && !isFound(next, kind: kind, soil: sprout.soil)
        let growth = grow(&next, sprout: sprout, measuredDay: bed.measuredDay)
        let giftSoil = giveOverdueSoil(&next)
        next.soilChoices[bed.day] = nil
        // 比這一天早一週以上的不會再長了，選過的土不用留
        next.soilChoices = next.soilChoices.filter { day, _ in
            guard let age = TowerCharges.daysAgo(day, from: bed.day) else { return false }
            return age < GardenTables.keepDays
        }
        progress = next
        return GardenHarvest(
            sprout: sprout, isNew: isNew, isRecord: bed.isRecord, giftSoil: giftSoil,
            growth: growth
        )
    }

    /// 從上一次拿到新土起拔滿 12 隻就送下一種。七種都有了就沒有。
    private static func giveOverdueSoil(_ progress: inout TowerProgress) -> GardenSoil? {
        let owned = soilCount(progress)
        let waited = progress.picked.count - progress.picksAtLastSoil
        guard owned < GardenTables.soils.count, waited >= GardenTables.picksPerGiftSoil else {
            return nil
        }
        progress.giftedSoilCount = owned + 1
        progress.picksAtLastSoil = progress.picked.count
        return GardenTables.soil(owned)
    }

    /// 選那一天要睡哪塊土。沒拿到的土、壞日期不收。
    public static func chooseSoil(_ progress: inout TowerProgress, day: String, soil: Int) {
        guard (0..<soilCount(progress)).contains(soil),
            TowerCharges.daysAgo(day, from: day) != nil
        else { return }
        progress.soilChoices[day] = soil
    }

    /// 拿到的土，新的在前。
    public static func soilOptions(
        _ progress: TowerProgress, group: MoveGroup
    ) -> [GardenSoilOption] {
        let clean = progress.sanitized()
        return (0..<soilCount(clean)).reversed().map { index in
            GardenSoilOption(
                soil: GardenTables.soil(index), found: found(clean, group: group, soil: index)
            )
        }
    }

    /// 有幾種土（1 到 7）：每一區打倒第一隻關主多一種，太久沒拿到新的也會送。
    /// 兩邊取多的那個，送過的那一種，之後打到那隻關主不會再給一次。
    public static func soilCount(_ progress: TowerProgress) -> Int {
        guard progress.round <= 0 else { return GardenTables.soils.count }
        let zone = TowerTables.clampedZone(progress.zone)
        let fromBosses = 1 + zone + (progress.floor > 0 ? 1 : 0)
        return min(GardenTables.soils.count, max(fromBosses, progress.giftedSoilCount))
    }

    /// 金大腿蔘、鐵大腿蔘、大腿蔘；小怪用牠自己的名字。
    public static func name(of sprout: GardenSprout) -> String {
        if let code = sprout.monster, let name = GardenTables.monsterName(code) { return name }
        let clean = sprout.sanitized()
        let kind = GardenTables.kinds(of: clean.group)[clean.slot]
        return (clean.isGold ? "金" : GardenTables.soil(clean.soil).prefix) + kind.name
    }

    /// 這塊土的圖鑑，十二格，照腿、推、拉、居家排。
    public static func dex(_ progress: TowerProgress, soil: Int) -> [GardenDexRow] {
        let clean = progress.sanitized()
        return GardenTables.kinds.map { kind in
            let same = clean.picked.filter { $0.isKind(kind, soil: soil) }
            return GardenDexRow(kind: kind, count: same.count)
        }
    }

    /// 拔到幾種了（土＋身形，最多 84）；金的算那種身形，小怪不算。
    public static func kindsFound(_ progress: TowerProgress) -> Int {
        let clean = progress.sanitized()
        return GardenTables.soils.indices.reduce(0) { total, soil in
            total + MoveGroup.allCases.reduce(0) { $0 + found(clean, group: $1, soil: soil) }
        }
    }

    /// 組數最多的那一排，一樣多取 allCases 先出現的。
    /// 一筆的組數夾在合理範圍，離譜的數字才不會加到爆掉。
    private static func mainGroup(_ entries: [LiftEntry]) -> MoveGroup {
        let range = Tables.setsRange
        var sets: [MoveGroup: Int] = [:]
        for entry in entries {
            guard let group = TowerMoves.group(of: entry.move.rawValue) else { continue }
            sets[group, default: 0] += max(range.lowerBound, min(range.upperBound, entry.sets))
        }
        return MoveGroup.allCases.reduce(.legs) { best, group in
            (sets[group] ?? 0) > (sets[best] ?? 0) ? group : best
        }
    }

    /// 選過就照選的；沒選就睡這一排還沒收齊的最新那塊，全收齊了睡最新的。
    private static func soil(_ progress: TowerProgress, day: String, group: MoveGroup) -> Int {
        let owned = 0..<soilCount(progress)
        if let chosen = progress.soilChoices[day], owned.contains(chosen) { return chosen }
        let unfinished = owned.last { index in
            found(progress, group: group, soil: index) < GardenTables.kindsPerGroup
        }
        return unfinished ?? owned.upperBound - 1
    }

    /// 走到過的區裡的小怪。
    private static func reachedMonsters(_ progress: TowerProgress) -> [TowerMonster] {
        let last = progress.round > 0 ? TowerTables.zoneCount - 1 : progress.zone
        return TowerTables.zones.prefix(TowerTables.clampedZone(last) + 1).flatMap(\.monsters)
    }

    static func found(_ progress: TowerProgress, group: MoveGroup, soil: Int) -> Int {
        GardenTables.kinds(of: group).filter { isFound(progress, kind: $0, soil: soil) }.count
    }

    private static func isFound(_ progress: TowerProgress, kind: GardenKind, soil: Int) -> Bool {
        progress.picked.contains { $0.isKind(kind, soil: soil) }
    }
}

/// 固定的骰子：同一個種子丟出來的一定一樣。Swift 的 Hasher 每次開 app 都會變，不能用。
/// 種子用 FNV-1a 折成一個數，再用 SplitMix64 一個一個丟；只用 FNV-1a 的話相鄰的日期會太像。
struct GardenDice {
    private var state: UInt64

    init(seed: String) {
        state = seed.utf8.reduce(GardenDice.offsetBasis) { hash, byte in
            (hash ^ UInt64(byte)) &* GardenDice.prime
        }
    }

    /// 0 到 count - 1。
    mutating func roll(_ count: Int) -> Int {
        state &+= GardenDice.step
        var mixed = state
        mixed = (mixed ^ (mixed >> GardenDice.firstShift)) &* GardenDice.firstMix
        mixed = (mixed ^ (mixed >> GardenDice.secondShift)) &* GardenDice.secondMix
        mixed ^= mixed >> GardenDice.thirdShift
        return Int(mixed % UInt64(max(1, count)))
    }

    private static let offsetBasis: UInt64 = 0xCBF2_9CE4_8422_2325
    private static let prime: UInt64 = 0x0000_0100_0000_01B3
    private static let step: UInt64 = 0x9E37_79B9_7F4A_7C15
    private static let firstMix: UInt64 = 0xBF58_476D_1CE4_E5B9
    private static let secondMix: UInt64 = 0x94D0_49BB_1331_11EB
    private static let firstShift: UInt64 = 30
    private static let secondShift: UInt64 = 27
    private static let thirdShift: UInt64 = 31
}
