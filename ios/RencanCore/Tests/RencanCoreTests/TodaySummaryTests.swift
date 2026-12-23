import XCTest

@testable import RencanCore

// 境界頁「今天」卡的三列（2026-12-23 介面重排）。全部是假資料。

private let today = "2026-03-11"
private let yesterday = "2026-03-10"
private let twoDaysAgo = "2026-03-09"

private func lift(_ move: MoveKey, on date: String = today, at time: Int = 0) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(time), date: date, move: move, kg: 60, reps: 5,
        sets: 3, createdAtMs: time
    )
}

private func bed(_ group: MoveGroup, on day: String, isRipe: Bool = true) -> GardenBed {
    GardenBed(day: day, group: group, soil: 0, isRipe: isRipe)
}

private func summary(
    beds: [GardenBed] = [], progress: TowerProgress = TowerProgress(), lifts: [LiftEntry] = []
) -> TodaySummary {
    TodaySummary(beds: beds, progress: progress, lifts: lifts, today: today)
}

final class TodaySummaryTests: XCTestCase {
    func test三樣都沒有就是空的() {
        let empty = summary()
        XCTAssertTrue(empty.isEmpty)
        XCTAssertFalse(empty.hasRipe)
        XCTAssertFalse(empty.hasCharges)
        XCTAssertFalse(empty.hasLifts)
        XCTAssertFalse(empty.isRipeFromYesterday)
    }

    func test有一樣就不是空的() {
        var progress = TowerProgress()
        progress.charges = ["squat"]
        XCTAssertFalse(summary(beds: [bed(.legs, on: yesterday)]).isEmpty)
        XCTAssertFalse(summary(progress: progress).isEmpty)
        XCTAssertFalse(summary(lifts: [lift(.squat)]).isEmpty)
    }

    func test還不能拔的不算() {
        let waiting = summary(beds: [bed(.legs, on: today, isRipe: false)])
        XCTAssertEqual(waiting.ripeCount, 0)
        XCTAssertTrue(waiting.ripeGroups.isEmpty)
        XCTAssertTrue(waiting.isEmpty)
    }

    func test只有昨天那一塊才寫昨天() {
        let fresh = summary(beds: [bed(.legs, on: yesterday), bed(.push, on: today, isRipe: false)])
        XCTAssertEqual(fresh.ripeCount, 1)
        XCTAssertEqual(fresh.ripeGroups, [.legs])
        XCTAssertTrue(fresh.isRipeFromYesterday)
        let older = summary(beds: [bed(.legs, on: twoDaysAgo)])
        XCTAssertFalse(older.isRipeFromYesterday)
        let both = summary(beds: [bed(.pull, on: twoDaysAgo), bed(.legs, on: yesterday)])
        XCTAssertEqual(both.ripeCount, 2)
        XCTAssertFalse(both.isRipeFromYesterday)
    }

    func test壞日期不算昨天() {
        let broken = summary(beds: [bed(.legs, on: "昨天")])
        XCTAssertEqual(broken.ripeCount, 1)
        XCTAssertFalse(broken.isRipeFromYesterday)
    }

    func test哪幾排舊的在前同一排只列一次() {
        let days = ["2026-03-07", "2026-03-08", twoDaysAgo, yesterday]
        let groups: [MoveGroup] = [.pull, .legs, .pull, .home]
        let beds = zip(groups, days).map { bed($0, on: $1) }
        let found = summary(beds: beds)
        XCTAssertEqual(found.ripeCount, 4)
        XCTAssertEqual(found.ripeGroups, [.pull, .legs, .home])
    }

    func test園子算出來的接得上() {
        let lifts = [lift(.squat, on: yesterday), lift(.bench, on: today)]
        let morning = GardenEngine.beds(
            TowerProgress(), lifts: lifts, measurements: [], today: today, hour: 7
        )
        let ready = TodaySummary(
            beds: morning, progress: TowerProgress(), lifts: lifts, today: today
        )
        XCTAssertEqual(ready.ripeCount, 1)
        XCTAssertEqual(ready.ripeGroups, [.legs])
        XCTAssertTrue(ready.isRipeFromYesterday)
        XCTAssertEqual(ready.moves.map(\.key), [.bench])
        let night = GardenEngine.beds(
            TowerProgress(), lifts: lifts, measurements: [], today: today, hour: 4
        )
        let early = TodaySummary(beds: night, progress: TowerProgress(), lifts: lifts, today: today)
        XCTAssertEqual(early.ripeCount, 0)
    }

    func test大招只算認得的() {
        var progress = TowerProgress()
        progress.charges = ["squat", "sword", "dead", "squat"]
        let found = summary(progress: progress)
        XCTAssertEqual(found.chargeCount, 3)
        XCTAssertTrue(found.hasCharges)
        progress.charges = ["sword"]
        XCTAssertFalse(summary(progress: progress).hasCharges)
    }

    func test關主格數夾在合理範圍() {
        var progress = TowerProgress()
        XCTAssertEqual(summary(progress: progress).bossCellsLeft, TowerTables.bossCells)
        progress.bossCells = 3
        XCTAssertEqual(summary(progress: progress).bossCellsLeft, 3)
        progress.bossCells = -5
        XCTAssertEqual(summary(progress: progress).bossCellsLeft, 1)
        progress.bossCells = 9999
        XCTAssertEqual(summary(progress: progress).bossCellsLeft, TowerTables.bossCells)
    }

    func test同一門記兩筆算一門照記的先後() {
        let earlier = [lift(.bench, at: 1), lift(.squat, at: 2)]
        let found = summary(lifts: earlier + [lift(.bench, at: 3), lift(.plank, at: 4)])
        XCTAssertEqual(found.moves.map(\.key), [.bench, .squat, .plank])
        XCTAssertTrue(found.hasLifts)
    }

    func test不是今天記的不算() {
        let found = summary(lifts: [lift(.squat, on: yesterday), lift(.dead, on: twoDaysAgo)])
        XCTAssertTrue(found.moves.isEmpty)
        XCTAssertTrue(found.isEmpty)
    }
}
