import XCTest

@testable import RencanCore

// 園子怎麼把人帶回去練（2026-12-23 補的兩條規則）：破紀錄那天一定長金的、太久沒拿到新土就送。
// 全部是假資料。

private let today = "2026-03-11"
private let yesterday = "2026-03-10"
private let morning = 7

private func sprout(
    _ group: MoveGroup, _ slot: Int, soil: Int = 0, on day: String = "2026-01-01"
) -> GardenSprout {
    GardenSprout(day: day, group: group, slot: slot, soil: soil, face: 0)
}

/// 從 2000-01-01 起一堆不同的日期，每個月只取前 28 天。
private func manyDays(_ count: Int) -> [String] {
    (0..<count).map { index in
        let parts = [2000 + index / 336, index / 28 % 12 + 1, index % 28 + 1]
        return parts.map { $0 < 10 ? "0" + String($0) : String($0) }.joined(separator: "-")
    }
}

private func ripeBed(_ day: String, _ group: MoveGroup = .legs, soil: Int = 0) -> GardenBed {
    GardenBed(day: day, group: group, soil: soil, isRipe: true)
}

final class GardenRecordTests: XCTestCase {
    private func heavy(
        _ move: MoveKey, _ weight: Double, on date: String, bodyweight: Double? = 70
    ) -> LiftEntry {
        LiftEntry(
            id: date + move.rawValue + String(weight), date: date, move: move, kg: weight,
            reps: 5, sets: 3, bodyweightKg: bodyweight
        )
    }

    private func isRecord(_ lifts: [LiftEntry]) -> Bool? {
        let beds = GardenEngine.beds(
            TowerProgress(), lifts: lifts, measurements: [], today: today, hour: morning
        )
        return beds.first { $0.day == yesterday }?.isRecord
    }

    func test比以前重才算破紀錄() {
        for bodyweight in [70, nil] as [Double?] {
            let old = heavy(.squat, 80, on: "2026-02-01", bodyweight: bodyweight)
            for (weight, expected) in [(82.5, true), (80, false), (60, false)] {
                let new = heavy(.squat, weight, on: yesterday, bodyweight: bodyweight)
                XCTAssertEqual(isRecord([old, new]), expected, String(weight))
            }
        }
    }

    func test第一次練別門的以後的都不算() {
        XCTAssertEqual(isRecord([heavy(.squat, 80, on: yesterday)]), false)
        // 同一天的互相不比
        let sameDay = [heavy(.squat, 60, on: yesterday), heavy(.squat, 80, on: yesterday)]
        XCTAssertEqual(isRecord(sameDay), false)
        let other = [heavy(.bench, 40, on: "2026-02-01"), heavy(.squat, 80, on: yesterday)]
        XCTAssertEqual(isRecord(other), false)
        // 今天做得更重，不影響昨天那一塊
        let old = heavy(.squat, 60, on: "2026-02-01")
        let later = [old, heavy(.squat, 80, on: yesterday), heavy(.squat, 100, on: today)]
        XCTAssertEqual(isRecord(later), true)
    }

    func test破紀錄一定是金的身形不變() {
        var progress = TowerProgress()
        // 第 4 隻本來會是小怪
        progress.picked = (0..<3).map { sprout(.home, $0) }
        for day in manyDays(100) {
            let bed = GardenBed(day: day, group: .legs, soil: 0, isRipe: true, isRecord: true)
            let golden = GardenEngine.preview(progress, bed: bed)
            XCTAssertTrue(golden.isGold, day)
            XCTAssertNil(golden.monster, day)
            let plain = GardenEngine.preview(progress, bed: ripeBed(day))
            XCTAssertEqual([golden.slot, golden.face], [plain.slot, plain.face], day)
        }
        let bed = GardenBed(day: yesterday, group: .legs, soil: 0, isRipe: true, isRecord: true)
        XCTAssertEqual(GardenEngine.pick(&progress, bed: bed)?.isRecord, true)
    }
}

final class GardenGiftSoilTests: XCTestCase {
    func test每十二隻沒新土就送一種送到七種() {
        var progress = TowerProgress()
        var gifts: [Int] = []
        for (index, day) in manyDays(100).enumerated() {
            let harvest = GardenEngine.pick(&progress, bed: ripeBed(day))
            guard let soil = harvest?.giftSoil else { continue }
            XCTAssertEqual((index + 1) % 12, 0, day)
            gifts.append(soil.index)
        }
        XCTAssertEqual(gifts, Array(1..<7))
        XCTAssertEqual(GardenEngine.soilCount(progress), 7)
    }

    func test打關主拿到新土就重新數() {
        var progress = TowerProgress()
        progress.picked = manyDays(11).map { sprout(.legs, 0, on: $0) }
        XCTAssertEqual(TowerEngine.defeatBoss(&progress).soil?.index, 1)
        XCTAssertEqual(progress.picksAtLastSoil, 11)
        XCTAssertNil(GardenEngine.pick(&progress, bed: ripeBed(yesterday))?.giftSoil)
    }

    func test送過的土關主不再給一次() {
        var progress = TowerProgress()
        progress.giftedSoilCount = 2
        XCTAssertNil(TowerEngine.defeatBoss(&progress).soil)
        XCTAssertEqual(GardenEngine.soilCount(progress), 2)
        // 打到下一區才又有新的
        progress.zone = 1
        progress.floor = 0
        XCTAssertEqual(TowerEngine.defeatBoss(&progress).soil?.index, 2)
    }

    func test存檔帶著送過的土壞數字夾回來() throws {
        var progress = TowerProgress()
        progress.giftedSoilCount = 3
        progress.picked = [sprout(.legs, 0)]
        progress.picksAtLastSoil = 1
        let data = try JSONEncoder().encode(progress)
        XCTAssertEqual(try JSONDecoder().decode(TowerProgress.self, from: data), progress)
        progress.giftedSoilCount = Int.max
        progress.picksAtLastSoil = Int.min
        XCTAssertEqual(GardenEngine.soilCount(progress), 7)
        XCTAssertEqual(progress.sanitized().giftedSoilCount, 7)
        XCTAssertEqual(progress.sanitized().picksAtLastSoil, 0)
    }
}
