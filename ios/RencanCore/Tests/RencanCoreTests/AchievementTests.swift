import Foundation
import XCTest

@testable import RencanCore

// 成就的判定（AchievementJudge）。答案都照目錄的門檻手算：
//   拿到那天 = 照日期由早到晚走，數字第一次到門檻的那一天。
// 身高 174 的男性、體重 70 時深蹲 5 下：50 公斤入門、60 小成、80 大成（同 CultivationTests）。
// 臥推、划船 40 公斤 5 下是 0.67 倍體重，入門（門檻 0.5）。
// 修為只靠道行時一天 10 點：6 天 60 點是築基中期，80 天 800 點是金丹初期。

private enum AchievementFixture {
    /// 從 2026-01-01 往後數 offset 天的日期字串。
    static func day(_ offset: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
        let start = DateComponents(calendar: calendar, year: 2026, month: 1, day: 1).date
        let date = calendar.date(byAdding: .day, value: offset, to: start ?? Date()) ?? Date()
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0
        )
    }

    static func lift(
        _ move: MoveKey, kg: Double, on date: String, bodyweightKg: Double? = 70,
        createdAtMs: Int = 0
    ) -> LiftEntry {
        LiftEntry(
            id: date + move.rawValue + String(kg), date: date, move: move, kg: kg, reps: 5,
            sets: 3, bodyweightKg: bodyweightKg, createdAtMs: createdAtMs
        )
    }

    /// 一天一筆輕的深蹲、沒帶體重，連續 count 天：修為只有道行，沒有功法等級。
    static func lightDays(_ count: Int) -> [LiftEntry] {
        (0..<count).map { lift(.squat, kg: 20, on: day($0), bodyweightKg: nil) }
    }

    static func weighing(
        _ kg: Double, bodyFat: Double, on date: String, lean: Double? = nil
    ) -> MeasurementEntry {
        MeasurementEntry(
            id: date + String(kg), date: date, weightKg: kg, bodyFatPercent: bodyFat,
            leanMassKg: lean
        )
    }

    static func report(
        _ lifts: [LiftEntry], _ measurements: [MeasurementEntry] = [], sex: Sex? = .male,
        timeZone: TimeZone? = TimeZone(identifier: "UTC")
    ) throws -> AchievementReport {
        let digest = try Digest(
            measurements: measurements, lifts: lifts, heightCm: 174, sex: sex, today: day(400)
        )
        return try AchievementJudge.report(for: digest, timeZone: XCTUnwrap(timeZone))
    }
}

private typealias Fixture = AchievementFixture

private func status(_ code: String, in report: AchievementReport) throws -> AchievementStatus {
    try XCTUnwrap(report.status(code: code), "目錄裡沒有 \(code)")
}

/// 目錄本身：語氣與代號。
final class AchievementCatalogTests: XCTestCase {
    func test目錄三十張五類都有代號不重複() {
        let all = AchievementCatalog.all
        XCTAssertEqual(all.count, 30)
        XCTAssertEqual(Set(all.map(\.code)).count, all.count, "代號重複")
        for category in AchievementCategory.allCases {
            XCTAssertFalse(all.filter { $0.category == category }.isEmpty, category.title)
        }
        XCTAssertEqual(all.filter(\.isSecret).count, 3)
    }

    func test名稱條件不用驚嘆號不寫解鎖印章只有一個字() {
        for achievement in AchievementCatalog.all {
            let text = achievement.name + achievement.condition
            for banned in ["！", "!", "解鎖", "加油"] {
                XCTAssertFalse(text.contains(banned), "\(achievement.code) 有「\(banned)」")
            }
            XCTAssertEqual(achievement.glyph.count, 1, "\(achievement.code) 的印章字")
        }
    }

    func test一筆紀錄都沒有全部沒拿到() throws {
        let report = try Fixture.report([])
        XCTAssertEqual(report.total, 30)
        XCTAssertEqual(report.earnedCount, 0)
        XCTAssertTrue(report.statuses.allSatisfy { $0.progress == 0 })
    }
}

/// 修煉：加起來幾天、總共舉了多少公斤、出關。
final class AchievementTrainingTests: XCTestCase {
    func test同一天記幾筆只算一天第七個修煉日拿到七日之功() throws {
        let sameDay = Fixture.lift(.bench, kg: 40, on: Fixture.day(0), bodyweightKg: nil)
        let report = try Fixture.report(Fixture.lightDays(7) + [sameDay])
        XCTAssertEqual(try status("X01", in: report).earnedOn, Fixture.day(0))
        XCTAssertEqual(try status("X02", in: report).earnedOn, Fixture.day(6))
        // 一月之功走了 7 ÷ 30
        let month = try status("X03", in: report)
        XCTAssertNil(month.earnedOn)
        XCTAssertEqual(month.progress, 7.0 / 30, accuracy: 1e-9)
    }

    func test中間隔幾天都算() throws {
        // 7 個修煉日，每隔 10 天一天：不是連續的也一樣拿到
        let sparse = (0..<7).map { index in
            Fixture.lift(.squat, kg: 20, on: Fixture.day(index * 10), bodyweightKg: nil)
        }
        let report = try Fixture.report(sparse)
        XCTAssertEqual(try status("X02", in: report).earnedOn, Fixture.day(60))
    }

    func test總重量照重量乘次數乘組數累加第七筆過一萬公斤() throws {
        // 100 公斤 × 5 下 × 3 組 = 1500 公斤一筆，6 筆 9000、第 7 筆 10500
        let lifts = (0..<7).map { index in
            Fixture.lift(.dead, kg: 100, on: Fixture.day(index), bodyweightKg: nil)
        }
        let report = try Fixture.report(lifts)
        XCTAssertEqual(try status("X06", in: report).earnedOn, Fixture.day(6))
        XCTAssertEqual(try status("X07", in: report).progress, 0.105, accuracy: 1e-9)
    }

    func test停了20天不算出關21天才算() throws {
        // 1/1 → 1/21 隔 20 天不算；1/21 → 2/11 隔 21 天，2/11 拿到
        let dates = ["2026-01-01", "2026-01-21", "2026-02-11"]
        let lifts = dates.map { Fixture.lift(.squat, kg: 20, on: $0, bodyweightKg: nil) }
        let early = try Fixture.report(Array(lifts.prefix(2)))
        XCTAssertNil(try status("X08", in: early).earnedOn)
        XCTAssertEqual(try status("X08", in: early).progress, 0)
        let later = try Fixture.report(lifts)
        XCTAssertEqual(try status("X08", in: later).earnedOn, "2026-02-11")
    }
}

/// 功法：最高等級、三排、練過幾門。
final class AchievementGongTests: XCTestCase {
    func test第一次練到大成那天拿到一門大成() throws {
        let small = Fixture.lift(.squat, kg: 60, on: "2026-01-01")
        let great = Fixture.lift(.squat, kg: 80, on: "2026-01-05")
        let report = try Fixture.report([small, great])
        XCTAssertEqual(try status("G01", in: report).earnedOn, "2026-01-01")
        XCTAssertEqual(try status("G02", in: report).earnedOn, "2026-01-05")
        XCTAssertNil(try status("G03", in: report).earnedOn)
    }

    func test腿推拉各一門入門才拿到三才() throws {
        let legs = Fixture.lift(.squat, kg: 50, on: "2026-01-01")
        let push = Fixture.lift(.bench, kg: 40, on: "2026-01-02")
        let pull = Fixture.lift(.row, kg: 40, on: "2026-01-03")
        let lifts = [legs, push, pull]
        let twoGroups = try Fixture.report([legs, push])
        XCTAssertNil(try status("G04", in: twoGroups).earnedOn)
        XCTAssertEqual(try status("G04", in: twoGroups).progress, 2.0 / 3, accuracy: 1e-9)
        let report = try Fixture.report(lifts)
        XCTAssertEqual(try status("G04", in: report).earnedOn, "2026-01-03")
        // 練過 3 門，六門走了一半
        XCTAssertEqual(try status("G05", in: report).progress, 0.5, accuracy: 1e-9)
    }

    func test居家功法不算進三才與練過幾門() throws {
        // 2026-12-12 加居家時多米說成就先不動：居家練到化境，三才、涉獵六門、一門入門都不動。
        let legs = Fixture.lift(.squat, kg: 50, on: "2026-01-01")
        let push = Fixture.lift(.bench, kg: 40, on: "2026-01-02")
        let home = LiftEntry(
            id: "home", date: "2026-01-03", move: .pushUp, kg: 0, reps: 60, sets: 1,
            bodyweightKg: 70
        )
        let report = try Fixture.report([legs, push, home])
        XCTAssertNil(try status("G04", in: report).earnedOn)
        XCTAssertEqual(try status("G05", in: report).progress, 2.0 / 6, accuracy: 1e-9)
        XCTAssertNil(try status("G03", in: report).earnedOn)
        let onlyHome = try Fixture.report([home])
        XCTAssertNil(try status("G01", in: onlyHome).earnedOn)
    }

    func test沒選性別等級類都拿不到練過幾門照算() throws {
        let lifts = [Fixture.lift(.squat, kg: 80, on: "2026-01-01")]
        let report = try Fixture.report(lifts, sex: nil)
        XCTAssertNil(try status("G01", in: report).earnedOn)
        XCTAssertEqual(try status("G01", in: report).progress, 0)
        XCTAssertEqual(try status("G05", in: report).progress, 1.0 / 6, accuracy: 1e-9)
    }
}

/// 體魄：記了幾次、根基穩固、FFMI 創新高、相隔天數。
final class AchievementPhysiqueTests: XCTestCase {
    func test第一次量拿到初次內視第十次拿到十度內觀() throws {
        let measurements = (0..<10).map { index in
            Fixture.weighing(70, bodyFat: 18, on: Fixture.day(index * 7))
        }
        let report = try Fixture.report([], measurements)
        XCTAssertEqual(try status("T01", in: report).earnedOn, Fixture.day(0))
        XCTAssertEqual(try status("T02", in: report).earnedOn, Fixture.day(63))
    }

    func test體脂剛好等於門檻也算根基穩固() throws {
        let unstable = Fixture.weighing(80, bodyFat: 24, on: "2026-01-01")
        let atLimit = Fixture.weighing(78, bodyFat: 20, on: "2026-02-01")
        let report = try Fixture.report([], [unstable, atLimit])
        XCTAssertEqual(try status("T03", in: report).earnedOn, "2026-02-01")
    }

    func testFFMI創新高第一次量的不算第四次量累計三次() throws {
        // 去脂 55、56、57、58，近三次平均是 55、55.5、56、57，每次都比以前高
        let leans: [Double] = [55, 56, 57, 58]
        let measurements = leans.enumerated().map { index, lean in
            Fixture.weighing(70, bodyFat: 15, on: Fixture.day(index * 10), lean: lean)
        }
        let three = try Fixture.report([], Array(measurements.prefix(3)))
        XCTAssertNil(try status("T04", in: three).earnedOn)
        XCTAssertEqual(try status("T04", in: three).progress, 2.0 / 3, accuracy: 1e-9)
        let report = try Fixture.report([], measurements)
        XCTAssertEqual(try status("T04", in: report).earnedOn, Fixture.day(30))
    }

    func test第一次量之後滿180天才拿到半載內觀() throws {
        // 1/1 到 6/29 是 179 天，到 6/30 是 180 天
        let first = Fixture.weighing(70, bodyFat: 18, on: "2026-01-01")
        let dayBefore = Fixture.weighing(70, bodyFat: 18, on: "2026-06-29")
        let onTheDay = Fixture.weighing(70, bodyFat: 18, on: "2026-06-30")
        let short = try Fixture.report([], [first, dayBefore])
        XCTAssertNil(try status("T06", in: short).earnedOn)
        let full = try Fixture.report([], [first, onTheDay])
        XCTAssertEqual(try status("T06", in: full).earnedOn, "2026-06-30")
    }
}

/// 境界與宗門：用突破紀錄的日期。
final class AchievementRealmTests: XCTestCase {
    func test第六天初次突破第八十天結丹() throws {
        let report = try Fixture.report(Fixture.lightDays(80))
        XCTAssertEqual(try status("J01", in: report).earnedOn, Fixture.day(5))
        XCTAssertEqual(try status("J02", in: report).earnedOn, Fixture.day(79))
        // 元嬰要 2300 點，800 點走了 800 ÷ 2300
        let nascent = try status("J03", in: report)
        XCTAssertNil(nascent.earnedOn)
        XCTAssertEqual(nascent.progress, 800.0 / 2300, accuracy: 1e-9)
    }

    func test修煉滿24天名入內門23天還沒() throws {
        let early = try Fixture.report(Fixture.lightDays(23))
        XCTAssertNil(try status("J05", in: early).earnedOn)
        XCTAssertEqual(try status("J05", in: early).progress, 23.0 / 24, accuracy: 1e-9)
        let report = try Fixture.report(Fixture.lightDays(24))
        XCTAssertEqual(try status("J05", in: report).earnedOn, Fixture.day(23))
    }
}

/// 秘密：半夜、除夕、2 月 29 日。
final class AchievementSecretTests: XCTestCase {
    /// 2025-12-31 18:30 UTC，台北是 2026-01-01 凌晨 2:30。
    private let halfPastTwoTaipei = 1_767_205_800_000
    /// 2026-01-01 凌晨 4:00 台北，已經不算半夜。
    private let fourOClockTaipei = 1_767_211_200_000

    func test台北凌晨兩點半記的拿到夜半練功四點整不算() throws {
        let taipei = TimeZone(secondsFromGMT: 8 * 3600)
        let atFour = Fixture.lift(
            .squat, kg: 20, on: "2026-01-01", bodyweightKg: nil, createdAtMs: fourOClockTaipei
        )
        let notYet = try Fixture.report([atFour], timeZone: taipei)
        XCTAssertNil(try status("M01", in: notYet).earnedOn)
        let atTwo = Fixture.lift(
            .bench, kg: 20, on: "2026-01-02", bodyweightKg: nil, createdAtMs: halfPastTwoTaipei
        )
        let report = try Fixture.report([atFour, atTwo], timeZone: taipei)
        XCTAssertEqual(try status("M01", in: report).earnedOn, "2026-01-02")
    }

    func test沒有建立時間的舊紀錄不算半夜() throws {
        // 建立時間 0 在 UTC 是 1970-01-01 的 0 點，不能被當成半夜記的
        let old = Fixture.lift(.squat, kg: 20, on: "2026-01-01", bodyweightKg: nil)
        let report = try Fixture.report([old])
        XCTAssertNil(try status("M01", in: report).earnedOn)
    }

    func test除夕與二月二十九日記的各拿一張沒拿到的進度一律是0() throws {
        let eve = Fixture.lift(.squat, kg: 20, on: "2026-02-16", bodyweightKg: nil)
        let before = try Fixture.report([eve])
        XCTAssertEqual(try status("M02", in: before).earnedOn, "2026-02-16")
        XCTAssertNil(try status("M03", in: before).earnedOn)
        XCTAssertEqual(try status("M03", in: before).progress, 0)
        let leap = Fixture.lift(.squat, kg: 20, on: "2028-02-29", bodyweightKg: nil)
        let report = try Fixture.report([eve, leap])
        XCTAssertEqual(try status("M03", in: report).earnedOn, "2028-02-29")
    }
}

/// 入口卡那一排的順序。
final class AchievementHighlightsTests: XCTestCase {
    func test最近拿到的在前接著是走得最遠的秘密不放() throws {
        // 7 天：初入山門（第 1 天）、初次突破（第 6 天，60 點）、七日之功（第 7 天）拿到，
        // 新的在前；第四張起是沒拿到的
        let report = try Fixture.report(Fixture.lightDays(7))
        let codes = report.highlights(limit: 4).map(\.achievement.code)
        XCTAssertEqual(Array(codes.prefix(3)), ["X02", "J01", "X01"])
        XCTAssertEqual(codes.count, 4)
        XCTAssertFalse(try status(codes[3], in: report).isEarned)
        let shown = report.highlights(limit: 30)
        XCTAssertFalse(shown.contains { $0.achievement.isSecret }, "沒拿到的秘密不該出現")
    }
}
