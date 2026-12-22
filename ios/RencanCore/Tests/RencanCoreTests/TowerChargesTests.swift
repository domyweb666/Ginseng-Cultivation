import XCTest

@testable import RencanCore

// 記幾組就拿幾發大招：照日期補發，不重複、不收回。全部是假資料。

private let today = "2026-03-11"

private func lift(
    _ move: MoveKey, sets: Int, on date: String = today, at time: Int = 0
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(time), date: date, move: move, kg: 60, reps: 5,
        sets: sets, createdAtMs: time
    )
}

private func collect(
    _ progress: inout TowerProgress, _ lifts: [LiftEntry], on day: String = today
) -> Int {
    TowerCharges.collect(&progress, lifts: lifts, today: day)
}

final class TowerChargesTests: XCTestCase {
    func test記幾組拿幾發先記的先拿() {
        var progress = TowerProgress()
        let lifts = [lift(.bench, sets: 2, at: 20), lift(.squat, sets: 3, at: 10)]
        XCTAssertEqual(collect(&progress, lifts), 5)
        XCTAssertEqual(progress.charges, ["squat", "squat", "squat", "bench", "bench"])
        XCTAssertEqual(TowerCharges.roomToday(progress, today: today), 7)
        XCTAssertEqual(collect(&progress, lifts), 0)
        XCTAssertEqual(progress.chargeTotal, 5)
    }

    func test改組數只補多的改少不收回() {
        var progress = TowerProgress()
        XCTAssertEqual(collect(&progress, [lift(.squat, sets: 3)]), 3)
        XCTAssertEqual(collect(&progress, [lift(.squat, sets: 5)]), 2)
        XCTAssertEqual(collect(&progress, [lift(.squat, sets: 1)]), 0)
        XCTAssertEqual(progress.chargeTotal, 5)
    }

    func test刪掉重記不會再發() {
        var progress = TowerProgress()
        XCTAssertEqual(collect(&progress, [lift(.squat, sets: 4)]), 4)
        XCTAssertEqual(collect(&progress, []), 0)
        XCTAssertEqual(collect(&progress, [lift(.squat, sets: 4, at: 99)]), 0)
        XCTAssertEqual(progress.chargeTotal, 4)
    }

    func test同一門分兩筆記加在一起() {
        var progress = TowerProgress()
        let lifts = [lift(.squat, sets: 2, at: 1), lift(.squat, sets: 3, at: 2)]
        XCTAssertEqual(collect(&progress, lifts), 5)
        XCTAssertEqual(progress.granted, [today: ["squat": 5]])
    }

    func test一天最多十二發() {
        var progress = TowerProgress()
        let lifts = [lift(.squat, sets: 8, at: 1), lift(.bench, sets: 8, at: 2)]
        XCTAssertEqual(collect(&progress, lifts), 12)
        XCTAssertEqual(progress.chargeCount(.legs), 8)
        XCTAssertEqual(progress.chargeCount(.push), 4)
        XCTAssertEqual(TowerCharges.roomToday(progress, today: today), 0)
        XCTAssertEqual(collect(&progress, lifts + [lift(.dead, sets: 5, at: 3)]), 0)
    }

    func test換一天又能拿舊的還在() {
        var progress = TowerProgress()
        var lifts = [lift(.squat, sets: 12)]
        XCTAssertEqual(collect(&progress, lifts), 12)
        lifts.append(lift(.bench, sets: 3, on: "2026-03-12"))
        XCTAssertEqual(collect(&progress, lifts, on: "2026-03-12"), 3)
        XCTAssertEqual(progress.chargeTotal, 15)
    }

    func test第一次啟動拿最近七天的更早和未來的不算() {
        var progress = TowerProgress()
        var lifts = [lift(.dead, sets: 2, on: "2026-03-10")]
        lifts.append(lift(.squat, sets: 3, on: "2026-03-05"))
        lifts.append(lift(.bench, sets: 4, on: "2026-03-04"))
        lifts.append(lift(.ohp, sets: 4, on: "2026-03-12"))
        lifts.append(lift(.row, sets: 4, on: "昨天"))
        XCTAssertEqual(collect(&progress, lifts), 5)
        XCTAssertEqual(progress.charges, ["squat", "squat", "squat", "dead", "dead"])
        XCTAssertEqual(progress.granted.keys.sorted(), ["2026-03-05", "2026-03-10"])
    }

    func test帳本只留最近七天招不過期() {
        var progress = TowerProgress()
        let lifts = [lift(.squat, sets: 3)]
        XCTAssertEqual(collect(&progress, lifts), 3)
        XCTAssertEqual(collect(&progress, lifts, on: "2026-03-18"), 0)
        XCTAssertEqual(progress.granted, [:])
        XCTAssertEqual(progress.chargeTotal, 3)
    }

    func test日期倒退一天再回來不會重複發() {
        var progress = TowerProgress()
        let lifts = [lift(.squat, sets: 3)]
        XCTAssertEqual(collect(&progress, lifts), 3)
        XCTAssertEqual(collect(&progress, lifts, on: "2026-03-10"), 0)
        XCTAssertEqual(collect(&progress, lifts), 0)
    }

    func test壞日期和離譜的組數不會當掉() {
        var progress = TowerProgress()
        let lifts = [lift(.squat, sets: Int.max, at: 1), lift(.squat, sets: Int.max, at: 2)]
        XCTAssertEqual(collect(&progress, lifts, on: "2026-99-99"), 0)
        XCTAssertEqual(progress, TowerProgress())
        XCTAssertEqual(collect(&progress, [lift(.bench, sets: -4)]), 0)
        XCTAssertEqual(collect(&progress, lifts), 12)
        progress.granted = [today: ["squat": Int.max, "bench": Int.max]]
        XCTAssertEqual(TowerCharges.roomToday(progress, today: today), 0)
    }
}
