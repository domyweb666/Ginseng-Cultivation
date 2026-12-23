import Foundation

// 小人蔘的年份（2026-12-23 多米要半年以上也有得玩）：拔到重複的也會讓那一種變老，沒有上限，也不會退。
// 練、破紀錄、打倒關主、量體組成都會加；量體組成只看有沒有量，不看數字。年份不影響大招。
// 數字是 .vibe/tools/garden_sim.py 用假資料跑三年看過的，要改先改那邊重跑。

/// 拔出來的這一隻讓那一種長了多少。
public struct GardenGrowth: Equatable {
    /// 長完之後一共幾年。
    public let years: Int
    /// 剛滿的整百年，例如 300；沒有跨過整百是 nil。
    public let century: Int?
}

/// 園子裡寫的「再幾年就滿幾年」。
public struct GardenGoal: Equatable {
    public let kind: GardenKind
    public let yearsLeft: Int
    public let century: Int
}

extension GardenSprout {
    /// 這一隻讓那一種長幾年。小怪不長；沒記的是年份出來以前拔的，照一般的補算。
    var grownYears: Int {
        guard monster == nil else { return 0 }
        let usual = GardenTables.yearsPerPick + (isGold ? GardenTables.goldYears : 0)
        return years ?? usual
    }

    func aged(_ years: Int) -> GardenSprout {
        GardenSprout(
            day: day, group: group, slot: slot, soil: soil, face: face, isGold: isGold,
            monster: monster, years: years
        )
    }
}

extension GardenEngine {
    /// 這種身形一共幾年，不管是哪塊土長的；沒拔過是 0。
    public static func years(_ progress: TowerProgress, group: MoveGroup, slot: Int) -> Int {
        total(progress.sanitized(), group: group, slot: slot)
    }

    /// 進來的要先 sanitized 過。拔的時候每一格都會算到，不要每次重新夾一遍。
    private static func total(_ clean: TowerProgress, group: MoveGroup, slot: Int) -> Int {
        clean.picked.reduce(0) { sum, sprout in
            guard sprout.group == group, sprout.slot == slot else { return sum }
            return sum + sprout.grownYears
        }
    }

    /// 園子裡看起來多老，0 到 4：滿 100、300、500、1000 年各大一級。
    public static func ageTier(years: Int) -> Int {
        GardenTables.tierYears.filter { years >= $0 }.count
    }

    /// 最快滿下一個一百年的那一種。土都收齊的那幾排才算：還沒收齊時會先長沒拔過的，不一定輪到牠。
    public static func nextGoal(_ progress: TowerProgress) -> GardenGoal? {
        let clean = progress.sanitized()
        let groups = MoveGroup.allCases.filter { isComplete(clean, group: $0) }
        let goals = groups.flatMap { GardenTables.kinds(of: $0) }.map { goal(clean, kind: $0) }
        return goals.min { $0.yearsLeft < $1.yearsLeft }
    }

    /// 這一排最快滿一百年的是第幾種，一樣快取前面的。
    static func closestSlot(_ progress: TowerProgress, group: MoveGroup) -> Int {
        let goals = GardenTables.kinds(of: group).map { goal(progress, kind: $0) }
        return goals.min { $0.yearsLeft < $1.yearsLeft }?.kind.slot ?? 0
    }

    /// 可以算數的那次量測是哪一天：最近 28 天內最後一次，而且離上次算過的滿 28 天。沒有是 nil。
    static func countedMeasurement(
        _ progress: TowerProgress, measurements: [MeasurementEntry], today: String
    ) -> String? {
        let recent = measurements.map(\.date).filter { day in
            guard let age = TowerCharges.daysAgo(day, from: today) else { return false }
            return (0..<GardenTables.measureDays).contains(age)
        }
        return recent.max().flatMap { isCounted(progress, measuredDay: $0) ? $0 : nil }
    }

    /// 把拔到的這隻加進園子，回報長了多少。小怪不長，關主與量測多的留給下一隻。
    static func grow(
        _ progress: inout TowerProgress, sprout: GardenSprout, measuredDay: String?
    ) -> GardenGrowth? {
        guard sprout.monster == nil else {
            progress.picked.append(sprout)
            return nil
        }
        let before = total(progress, group: sprout.group, slot: sprout.slot)
        var added = sprout.grownYears + progress.pendingYears
        progress.pendingYears = 0
        if let measuredDay, isCounted(progress, measuredDay: measuredDay) {
            added += GardenTables.measureYears
            progress.lastMeasuredDay = measuredDay
        }
        progress.picked.append(sprout.aged(added))
        let after = before + added
        let century = after / GardenTables.century * GardenTables.century
        return GardenGrowth(years: after, century: century > before ? century : nil)
    }

    private static func isCounted(_ progress: TowerProgress, measuredDay: String) -> Bool {
        guard let last = progress.lastMeasuredDay,
            let gap = TowerCharges.daysAgo(last, from: measuredDay)
        else { return true }
        return gap >= GardenTables.measureDays
    }

    private static func isComplete(_ progress: TowerProgress, group: MoveGroup) -> Bool {
        (0..<soilCount(progress)).allSatisfy { soil in
            found(progress, group: group, soil: soil) == GardenTables.kindsPerGroup
        }
    }

    private static func goal(_ progress: TowerProgress, kind: GardenKind) -> GardenGoal {
        let now = total(progress, group: kind.group, slot: kind.slot)
        let next = (now / GardenTables.century + 1) * GardenTables.century
        return GardenGoal(kind: kind, yearsLeft: next - now, century: next)
    }
}
