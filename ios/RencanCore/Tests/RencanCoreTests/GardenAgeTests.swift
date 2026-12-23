import XCTest

@testable import RencanCore

// 小人蔘的年份（2026-12-23）：拔、破紀錄、打倒關主、量體組成都會變老，沒有上限。全部是假資料。

private let today = "2026-03-11"
private let yesterday = "2026-03-10"

private func sprout(
    _ slot: Int, soil: Int = 0, gold: Bool = false, monster: String? = nil, years: Int? = nil
) -> GardenSprout {
    GardenSprout(
        day: "2026-01-01", group: .legs, slot: slot, soil: soil, face: 0, isGold: gold,
        monster: monster, years: years
    )
}

private func bed(
    _ day: String = yesterday, record: Bool = false, measured: String? = nil
) -> GardenBed {
    GardenBed(
        day: day, group: .legs, soil: 0, isRipe: true, isRecord: record, measuredDay: measured
    )
}

private func legYears(_ progress: TowerProgress) -> [Int] {
    (0..<3).map { GardenEngine.years(progress, group: .legs, slot: $0) }
}

private func measurement(_ day: String) -> MeasurementEntry {
    MeasurementEntry(id: day, date: day, weightKg: 70, bodyFatPercent: 15)
}

final class GardenAgeTests: XCTestCase {
    func test以前拔的照一般補算小怪不算() {
        var progress = TowerProgress()
        progress.picked = [sprout(0), sprout(0, soil: 3, gold: true)]
        progress.picked += [sprout(1, years: 70), sprout(2, monster: "m11")]
        XCTAssertEqual(legYears(progress), [40, 70, 0])
    }

    func test一般十年破紀錄三十年關主和量測加在下一隻() {
        var plain = TowerProgress()
        XCTAssertEqual(GardenEngine.pick(&plain, bed: bed())?.growth?.years, 10)
        var golden = TowerProgress()
        XCTAssertEqual(GardenEngine.pick(&golden, bed: bed(record: true))?.growth?.years, 30)
        var full = TowerProgress()
        _ = TowerEngine.defeatBoss(&full)
        _ = TowerEngine.defeatBoss(&full)
        let harvest = GardenEngine.pick(&full, bed: bed(record: true, measured: today))
        XCTAssertEqual(harvest?.growth?.years, 70)
        XCTAssertEqual(full.pendingYears, 0)
        XCTAssertEqual(full.lastMeasuredDay, today)
        XCTAssertEqual(legYears(full).max(), 70)
    }

    func test拔到小怪不長多的留給下一隻() {
        var progress = TowerProgress()
        progress.picked = [sprout(0), sprout(1), sprout(2)]
        progress.pendingYears = 10
        let harvest = GardenEngine.pick(&progress, bed: bed(measured: today))
        XCTAssertNotNil(harvest?.sprout.monster)
        XCTAssertNil(harvest?.growth)
        XCTAssertEqual(progress.pendingYears, 10)
        XCTAssertNil(progress.lastMeasuredDay)
        XCTAssertEqual(legYears(progress), [10, 10, 10])
    }

    func test滿一百年才慶祝() {
        // 01-25 那天骰到金的，所以是三十年
        for (before, century) in [(60, nil), (70, 100), (100, nil), (290, 300)] as [(Int, Int?)] {
            var progress = TowerProgress()
            progress.picked = (0..<3).map { sprout($0, years: before) }
            let harvest = GardenEngine.pick(&progress, bed: bed("2026-01-25"))
            XCTAssertEqual(harvest?.growth?.years, before + 30)
            XCTAssertEqual(harvest?.growth?.century, century, String(before))
        }
    }

    func test幾年大一級() {
        let tiers = [0, 99, 100, 299, 300, 500, 999, 1000, 9000].map(GardenEngine.ageTier)
        XCTAssertEqual(tiers, [0, 0, 1, 1, 2, 3, 3, 4, 4])
    }
}

final class GardenMeasureTests: XCTestCase {
    private func counted(_ days: [String], last: String? = nil) -> String? {
        var progress = TowerProgress()
        progress.lastMeasuredDay = last
        return GardenEngine.countedMeasurement(
            progress, measurements: days.map(measurement), today: today
        )
    }

    func test二十八天算一次只看最近的() {
        XCTAssertNil(counted([]))
        XCTAssertEqual(counted(["2026-03-01", yesterday]), yesterday)
        // 太久以前的、未來的、壞日期都不算
        XCTAssertNil(counted(["2026-02-11", "2026-03-12", "昨天"]))
        XCTAssertEqual(counted(["2026-02-12"]), "2026-02-12")
        // 每個月同一天量，二月也算得到
        XCTAssertEqual(counted(["2026-03-01"], last: "2026-02-01"), "2026-03-01")
        XCTAssertNil(counted(["2026-03-01"], last: "2026-02-02"))
        XCTAssertNil(counted([yesterday], last: yesterday))
    }

    func test兩塊土只有第一隻拿到() {
        var progress = TowerProgress()
        let first = GardenEngine.pick(&progress, bed: bed("2026-03-09", measured: today))
        // 畫面還沒重算、拿著舊的那一塊來拔，也不會再加一次
        let second = GardenEngine.pick(&progress, bed: bed(measured: today))
        XCTAssertEqual(first?.growth?.years, 30)
        let total = legYears(progress).reduce(0, +)
        XCTAssertEqual(total, 40)
        XCTAssertNotNil(second)
    }
}

final class GardenGoalTests: XCTestCase {
    func test收齊的那幾排才寫再幾年() {
        var progress = TowerProgress()
        progress.picked = [sprout(0, years: 90), sprout(1, years: 250)]
        XCTAssertNil(GardenEngine.nextGoal(progress))
        progress.picked.append(sprout(2, years: 20))
        let goal = GardenEngine.nextGoal(progress)
        XCTAssertEqual(goal?.kind.code, "legs0")
        XCTAssertEqual(goal?.yearsLeft, 10)
        XCTAssertEqual(goal?.century, 100)
        // 又拿到新的土，先長沒拔過的
        progress.giftedSoilCount = 2
        XCTAssertNil(GardenEngine.nextGoal(progress))
    }

    func test收齊後多半長最快滿一百年的那種() {
        var progress = TowerProgress()
        progress.picked = [10, 90, 20, 10].enumerated().map { index, years in
            sprout(index % 3, years: years)
        }
        let months = (2000..<2020).flatMap { year in (10...12).map { "\(year)-\($0)-" } }
        let days = months.flatMap { month in (10...28).map { month + String($0) } }
        let slots = days.map { GardenEngine.preview(progress, bed: bed($0)).slot }
        let share = Double(slots.filter { $0 == 1 }.count) / Double(slots.count)
        XCTAssertEqual(share, 0.867, accuracy: 0.03)
    }

    func test存檔帶著年份壞數字夾回來() throws {
        var progress = TowerProgress()
        progress.pendingYears = 20
        progress.lastMeasuredDay = yesterday
        progress.picked = [sprout(0, years: 50)]
        let data = try JSONEncoder().encode(progress)
        XCTAssertEqual(try JSONDecoder().decode(TowerProgress.self, from: data), progress)
        progress.pendingYears = Int.min
        progress.lastMeasuredDay = "昨天"
        progress.picked = [sprout(0, years: Int.max), sprout(0, years: Int.min)]
        XCTAssertEqual(progress.sanitized().pendingYears, 0)
        XCTAssertEqual(legYears(progress), [100_000, 0, 0])
        XCTAssertNotNil(GardenEngine.pick(&progress, bed: bed(measured: today)))
        XCTAssertEqual(progress.lastMeasuredDay, today)
    }
}
