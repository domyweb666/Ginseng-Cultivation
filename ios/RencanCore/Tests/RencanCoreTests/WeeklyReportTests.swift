import XCTest

@testable import RencanCore

// 週報（WeeklyReport.swift，2026-12-15 多米同意的規則）。
// 今天預設 2026-12-15（週二）：週報看 12-07（一）到 12-13（日），再前一週是 11-30 到 12-06。
// 體重 70 公斤。深蹲 100 公斤 5 下的推估 1RM 是 100 ×（1 + 5 ÷ 30）= 116.67，105 公斤是 122.5。

private let tuesday = "2026-12-15"

private func weighing(on date: String, kg: Double = 70) -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: kg, bodyFatPercent: 15)
}

private let body = [weighing(on: "2026-01-01")]

private func lift(
    _ move: MoveKey, _ kg: Double, reps: Int = 5, on date: String, at time: Int = 0
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(time), date: date, move: move, kg: kg, reps: reps,
        sets: 3, createdAtMs: time
    )
}

private func optionalReport(
    _ lifts: [LiftEntry], today: String = tuesday, measurements: [MeasurementEntry] = body
) throws -> WeeklyReport? {
    try WeeklyReporter.report(lifts: lifts, measurements: measurements, today: today)
}

private func report(
    _ lifts: [LiftEntry], today: String = tuesday, measurements: [MeasurementEntry] = body
) throws -> WeeklyReport {
    try XCTUnwrap(optionalReport(lifts, today: today, measurements: measurements))
}

private func move(_ key: MoveKey) throws -> Move {
    try XCTUnwrap(Tables.moves.first { $0.key == key })
}

/// 十月記兩筆，最後一筆在 last：總共三筆。
private func threeTimes(_ key: MoveKey, lastOn last: String) -> [LiftEntry] {
    [lift(key, 60, on: "2026-10-01"), lift(key, 60, on: "2026-10-02"), lift(key, 60, on: last)]
}

/// 天數與日期字串互換。
final class WeeklyDateTests: XCTestCase {
    func test天數換回日期來回一致含閏年跨年() throws {
        // 三段各 500 天：1970 年前後（負的天數）、2000 年 2 月 29 日與跨年、2024 年 2 月 29 日
        for start in ["1969-12-01", "1999-12-01", "2023-12-01"] {
            let first = try Formulas.dayNumber(of: start)
            for number in first..<(first + 500) {
                let text = try WeeklyReporter.dateString(dayNumber: number)
                XCTAssertEqual(try Formulas.dayNumber(of: text), number)
            }
        }
    }

    func test已知日期換回來一字不差() throws {
        let known = ["1970-01-01", "1969-12-31", "2000-02-29", "2024-02-29", "2027-01-01"]
        for text in known {
            let number = try Formulas.dayNumber(of: text)
            XCTAssertEqual(try WeeklyReporter.dateString(dayNumber: number), text)
        }
    }

    func test年份不是四位數就丟錯() throws {
        let beforeYearZero = try Formulas.dayNumber(of: "0000-01-01") - 1
        XCTAssertThrowsError(try WeeklyReporter.dateString(dayNumber: beforeYearZero)) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }

    func test週一跟Formulas的本週同一個算法() throws {
        // 連續 60 天當今天：週報的週日不在「本週」，隔天（週一）在
        let start = try Formulas.dayNumber(of: "2026-11-01")
        for number in start..<(start + 60) {
            let today = try WeeklyReporter.dateString(dayNumber: number)
            let result = try report([lift(.squat, 60, on: "2025-01-01")], today: today)
            let monday = try WeeklyReporter.dateString(
                dayNumber: Formulas.dayNumber(of: result.weekEnd) + 1
            )
            let counted = try Formulas.daysThisWeek([result.weekEnd, monday], today: today)
            XCTAssertEqual(counted, [monday])
            XCTAssertEqual(try Formulas.daysBetween(result.weekStart, result.weekEnd), 6)
        }
    }
}

/// 看哪一週、哪些紀錄。
final class WeeklyWindowTests: XCTestCase {
    func test新手回nil() throws {
        XCTAssertNil(try optionalReport([]))
        XCTAssertNil(try optionalReport([lift(.squat, 60, on: "2026-12-14")]))
    }

    func test週二看的是上週一到週日() throws {
        let lifts = [lift(.squat, 60, on: "2026-12-07"), lift(.squat, 60, on: "2026-12-14")]
        let result = try report(lifts)
        XCTAssertEqual(result.weekStart, "2026-12-07")
        XCTAssertEqual(result.weekEnd, "2026-12-13")
        XCTAssertEqual(result.trainDays, 1)
        XCTAssertEqual(result.lastTrainedDate, "2026-12-07")
    }

    func test週一看得到上週日() throws {
        let result = try report([lift(.squat, 60, on: "2026-12-13")], today: "2026-12-14")
        XCTAssertEqual(result.weekStart, "2026-12-07")
        XCTAssertEqual(result.trainDays, 1)
    }

    func test週日看的是再上一週() throws {
        let lifts = [lift(.squat, 60, on: "2026-12-06"), lift(.squat, 60, on: "2026-12-13")]
        let result = try report(lifts, today: "2026-12-13")
        XCTAssertEqual(result.weekStart, "2026-11-30")
        XCTAssertEqual(result.weekEnd, "2026-12-06")
        XCTAssertEqual(result.trainDays, 1)
        XCTAssertEqual(result.lastTrainedDate, "2026-12-06")
    }

    func test跨年那週() throws {
        let lifts = [lift(.squat, 60, on: "2026-12-29"), lift(.bench, 40, on: "2027-01-02")]
        let result = try report(lifts, today: "2027-01-05")
        XCTAssertEqual(result.weekStart, "2026-12-28")
        XCTAssertEqual(result.weekEnd, "2027-01-03")
        XCTAssertEqual(result.trainDays, 2)
    }

    func test今天之後的紀錄不影響() throws {
        let base = [lift(.squat, 100, on: "2026-11-20"), lift(.squat, 105, on: "2026-12-08")]
        let later = [lift(.squat, 140, on: "2026-12-14"), lift(.dead, 200, on: "2026-12-21")]
        let heavier = weighing(on: "2026-12-14", kg: 90)
        let withLater = try report(base + later, measurements: body + [heavier])
        XCTAssertEqual(withLater, try report(base))
    }

    func test日期壞掉丟錯() {
        let broken = [lift(.squat, 60, on: "2026/12/08")]
        XCTAssertThrowsError(try optionalReport(broken)) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
        XCTAssertThrowsError(try optionalReport([], today: "2026-02-30")) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
        let badWeight = [weighing(on: "12-08")]
        let good = [lift(.squat, 60, on: "2026-12-08")]
        XCTAssertThrowsError(try optionalReport(good, measurements: badWeight)) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }
}

/// 長短與天數。
final class WeeklyKindTests: XCTestCase {
    func test練三天是完整版同一天兩筆算一天() throws {
        let sameDay = [lift(.squat, 60, on: "2026-12-07"), lift(.bench, 40, on: "2026-12-07")]
        let others = [lift(.row, 40, on: "2026-12-09"), lift(.squat, 60, on: "2026-12-11")]
        let result = try report(sameDay + others)
        XCTAssertEqual(result.kind, .full)
        XCTAssertEqual(result.trainDays, 3)
        XCTAssertEqual(result.moveCount, 3)
        XCTAssertEqual(result.comeback, [])
    }

    func test練一兩天是短版() throws {
        let two = [lift(.squat, 60, on: "2026-12-08"), lift(.squat, 60, on: "2026-12-10")]
        XCTAssertEqual(try report(two).kind, .short)
        XCTAssertEqual(try report([lift(.squat, 60, on: "2026-12-08")]).kind, .short)
    }

    func test沒練是回來版() throws {
        let result = try report([lift(.squat, 60, on: "2026-11-20")])
        XCTAssertEqual(result.kind, .comeback)
        XCTAssertEqual(result.trainDays, 0)
        XCTAssertEqual(result.finding, .steady)
        XCTAssertNil(result.nextStep)
        XCTAssertNil(result.topGain)
        XCTAssertEqual(result.lastTrainedDate, "2026-11-20")
    }

    func test再前一週的天數只算那七天() throws {
        let outside = [lift(.squat, 60, on: "2026-11-29"), lift(.squat, 60, on: "2026-12-08")]
        let inside = ["2026-11-30", "2026-12-02", "2026-12-02", "2026-12-06"].map {
            lift(.bench, 40, on: $0)
        }
        let result = try report(outside + inside)
        XCTAssertEqual(result.previousTrainDays, 3)
        XCTAssertEqual(result.trainDays, 1)
    }
}

/// 破紀錄。
final class WeeklyGainTests: XCTestCase {
    func test破紀錄照進步多少排() throws {
        let newBench = lift(.bench, 70, on: "2026-12-09")
        let squat = [lift(.squat, 100, on: "2026-11-20"), lift(.squat, 105, on: "2026-12-08")]
        let result = try report(squat + [lift(.bench, 60, on: "2026-11-21"), newBench])
        guard case .records(let gains) = result.finding else { return XCTFail("應該是破紀錄") }
        XCTAssertEqual(gains.map(\.move.key), [.bench, .squat])
        XCTAssertEqual(gains[0].gainKg, 70 * 35 / 30 - 70, accuracy: 1e-9)
        XCTAssertEqual(gains[1].previousBestKg, 100 * 35 / 30, accuracy: 1e-9)
        XCTAssertEqual(gains[1].weekBestKg, 122.5, accuracy: 1e-9)
        XCTAssertEqual(result.topGain, gains[0])
        XCTAssertEqual(result.nextStep, .holdWeight(lift: newBench))
    }

    func test進步一樣多照功法順序() throws {
        let bench = [lift(.bench, 100, on: "2026-11-20"), lift(.bench, 105, on: "2026-12-08")]
        let squat = [lift(.squat, 100, on: "2026-11-20"), lift(.squat, 105, on: "2026-12-08")]
        let result = try report(bench + squat)
        guard case .records(let gains) = result.finding else { return XCTFail("應該是破紀錄") }
        XCTAssertEqual(gains.map(\.move.key), [.squat, .bench])
    }

    func test以前沒記過或沒變重都不算進步() throws {
        let same = [lift(.squat, 100, on: "2026-11-20"), lift(.squat, 100, on: "2026-12-08")]
        let result = try report(same + [lift(.dead, 100, on: "2026-12-09")])
        XCTAssertNil(result.topGain)
        XCTAssertEqual(result.finding, .steady)
    }

    func test比的是以前最好那筆不是最後那筆() throws {
        let earlier = [lift(.squat, 110, on: "2026-11-01"), lift(.squat, 100, on: "2026-11-20")]
        XCTAssertNil(try report(earlier + [lift(.squat, 105, on: "2026-12-08")]).topGain)
    }

    func test這週那筆是推估最高的一筆() throws {
        let best = lift(.squat, 105, on: "2026-12-08")
        let week = [lift(.squat, 110, reps: 3, on: "2026-12-10"), best]
        let result = try report([lift(.squat, 100, on: "2026-11-20")] + week)
        let gain = try XCTUnwrap(result.topGain)
        XCTAssertEqual(gain.lift, best)
        XCTAssertEqual(gain.weekBestKg, 122.5, accuracy: 1e-9)
    }

    func test居家功法不算破紀錄() throws {
        let earlier = lift(.pushUp, 0, reps: 10, on: "2026-11-20")
        let pushUps = [earlier, lift(.pushUp, 0, reps: 20, on: "2026-12-08")]
        XCTAssertNil(try report(pushUps).topGain)
    }

    func test沒有體重或週日之後才量的體重都不算() throws {
        let lifts = [lift(.squat, 100, on: "2026-11-20"), lift(.squat, 105, on: "2026-12-08")]
        XCTAssertNil(try report(lifts, measurements: []).topGain)
        XCTAssertNil(try report(lifts, measurements: [weighing(on: "2026-12-14")]).topGain)
        XCTAssertNotNil(try report(lifts, measurements: [weighing(on: "2026-12-13")]).topGain)
    }
}

/// 好久沒碰。11-22 到週日 12-13 剛好 21 天。這週只記一筆第一次的臥推（不是破紀錄、推 1 拉 0）。
final class WeeklyUntouchedTests: XCTestCase {
    private let firstBench = lift(.bench, 40, on: "2026-12-08")

    func test剛好21天是好久沒碰下一步排回來() throws {
        let squats = threeTimes(.squat, lastOn: "2026-11-22")
        let result = try report(squats + [firstBench])
        XCTAssertEqual(result.finding, .untouched(move: try move(.squat), lastLift: squats[2]))
        XCTAssertEqual(result.nextStep, .resume(move: try move(.squat), lastLift: squats[2]))
    }

    func test20天或只記過兩筆都不算() throws {
        let recent = try report(threeTimes(.squat, lastOn: "2026-11-23") + [firstBench])
        XCTAssertEqual(recent.finding, .steady)
        XCTAssertEqual(recent.nextStep, .addLittle(lift: firstBench))
        let twice = [lift(.squat, 60, on: "2026-10-01"), lift(.squat, 60, on: "2026-11-01")]
        XCTAssertEqual(try report(twice + [firstBench]).finding, .steady)
    }

    func test幾門都符合取總筆數最多的() throws {
        let deads = threeTimes(.dead, lastOn: "2026-10-05") + [lift(.dead, 60, on: "2026-09-01")]
        let result = try report(threeTimes(.squat, lastOn: "2026-11-10") + deads + [firstBench])
        XCTAssertEqual(result.finding, .untouched(move: try move(.dead), lastLift: deads[2]))
    }

    func test筆數一樣取最後一次比較近的再照功法順序() throws {
        let rows = threeTimes(.row, lastOn: "2026-11-10")
        let squats = threeTimes(.squat, lastOn: "2026-11-01")
        let nearer = try report(squats + rows + [firstBench])
        XCTAssertEqual(nearer.finding, .untouched(move: try move(.row), lastLift: rows[2]))
        let sameDay = threeTimes(.squat, lastOn: "2026-11-10")
        let tied = try report(rows + sameDay + [firstBench])
        XCTAssertEqual(tied.finding, .untouched(move: try move(.squat), lastLift: sameDay[2]))
    }

    func test破紀錄排在好久沒碰前面() throws {
        let gain = [lift(.bench, 40, on: "2026-11-30"), lift(.bench, 45, on: "2026-12-08")]
        let result = try report(threeTimes(.squat, lastOn: "2026-11-01") + gain)
        guard case .records = result.finding else { return XCTFail("應該是破紀錄") }
    }
}

/// 推拉失衡。這週的都是第一次記，不會破紀錄。
final class WeeklyBalanceTests: XCTestCase {
    private func week(_ keys: [MoveKey]) -> [LiftEntry] {
        keys.map { lift($0, 40, on: "2026-12-08") }
    }

    func test推2拉1是失衡下一步排回拉最久沒練的() throws {
        let oldDead = lift(.dead, 100, on: "2026-11-01")
        let result = try report([oldDead] + week([.bench, .ohp, .row]))
        XCTAssertEqual(result.finding, .unbalanced(push: 2, pull: 1))
        XCTAssertEqual(result.nextStep, .resume(move: try move(.dead), lastLift: oldDead))
    }

    func test推2拉2和推1拉0都不是失衡() throws {
        XCTAssertEqual(try report(week([.bench, .ohp, .row, .curl])).finding, .steady)
        XCTAssertEqual(try report(week([.bench])).finding, .steady)
    }

    func test推2拉0沒練過拉就請他試拉() throws {
        let result = try report(week([.bench, .ohp]))
        XCTAssertEqual(result.finding, .unbalanced(push: 2, pull: 0))
        XCTAssertEqual(result.nextStep, .tryGroup(.pull))
    }

    func test拉多推少排回推() throws {
        let oldBench = lift(.bench, 60, on: "2026-11-15")
        let result = try report([oldBench] + week([.row, .curl, .dead]))
        XCTAssertEqual(result.finding, .unbalanced(push: 0, pull: 3))
        XCTAssertEqual(result.nextStep, .resume(move: try move(.bench), lastLift: oldBench))
    }

    func test腿和居家不算推拉() throws {
        let mixed = week([.squat, .squat, .pushUp, .pushUp, .bench])
        XCTAssertEqual(try report(mixed).finding, .steady)
    }
}

/// 持平：這週記最多筆的那門，它這週的最後一筆。
final class WeeklySteadyTests: XCTestCase {
    func test挑最多筆的那門同一天取最後建的() throws {
        let last = lift(.airSquat, 0, reps: 30, on: "2026-12-11", at: 9)
        let earlier = lift(.airSquat, 0, reps: 30, on: "2026-12-11", at: 5)
        let airSquats = [lift(.airSquat, 0, reps: 30, on: "2026-12-09"), last, earlier]
        let result = try report([lift(.squat, 60, on: "2026-12-08")] + airSquats)
        XCTAssertEqual(result.finding, .steady)
        XCTAssertEqual(result.nextStep, .addLittle(lift: last))
    }

    func test一樣多照功法順序() throws {
        let squat = lift(.squat, 60, on: "2026-12-09")
        let result = try report([lift(.bench, 40, on: "2026-12-08"), squat])
        XCTAssertEqual(result.nextStep, .addLittle(lift: squat))
    }
}

/// 回來版：最近三門、打九折。
final class WeeklyComebackTests: XCTestCase {
    /// 預期的一門：上次那筆、建議重量、建議次數。
    private func item(_ lift: LiftEntry, _ kg: Double, _ count: Int) throws -> ComebackItem {
        try ComebackItem(
            move: move(lift.move), lastLift: lift, suggestedKg: kg, suggestedCount: count
        )
    }

    func test取最近三門重量打九折取2點5的倍數() throws {
        let squat = lift(.squat, 85, on: "2026-11-20")
        let bench = lift(.bench, 60, reps: 8, on: "2026-11-25")
        let dead = lift(.dead, 110, reps: 3, on: "2026-11-28")
        let result = try report([lift(.ohp, 40, on: "2026-11-01"), squat, bench, dead])
        let expected = try [item(dead, 97.5, 3), item(bench, 52.5, 8), item(squat, 75, 5)]
        XCTAssertEqual(result.comeback, expected)
    }

    func test居家次數秒數打九折負重照上次至少一下() throws {
        let pushUp = lift(.pushUp, 5, reps: 15, on: "2026-12-01")
        let plank = lift(.plank, 0, reps: 60, on: "2026-12-02")
        let sitUp = lift(.sitUp, 0, reps: 1, on: "2026-12-03")
        let result = try report([pushUp, plank, sitUp])
        let expected = try [item(sitUp, 0, 1), item(plank, 0, 54), item(pushUp, 5, 13)]
        XCTAssertEqual(result.comeback, expected)
    }

    func test一樣近照功法順序同一天取最後建的() throws {
        let laterBench = lift(.bench, 62.5, on: "2026-12-01", at: 9)
        let squat = lift(.squat, 100, on: "2026-12-01")
        let result = try report([lift(.bench, 60, on: "2026-12-01", at: 1), laterBench, squat])
        let expected = try [item(squat, 90, 5), item(laterBench, 55, 5)]
        XCTAssertEqual(result.comeback, expected)
    }

    func test額外負重打折後不低於0() throws {
        let pull = lift(.pull, 2, on: "2026-12-01")
        let dip = lift(.dip, 10, on: "2026-12-02")
        let expected = try [item(dip, 7.5, 5), item(pull, 0, 5)]
        XCTAssertEqual(try report([pull, dip]).comeback, expected)
    }
}
