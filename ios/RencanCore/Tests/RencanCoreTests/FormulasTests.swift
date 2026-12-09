import XCTest

@testable import RencanCore

/// FFMI、去脂體重、天數的算法。答案都是拿網頁版 index.html 的程式算出來的
/// （身高校正 2026-11-23 兩邊一起從 6.1 改成 6.3）。
/// 境界與突破紀錄 2026-12-09 改修為制，不再對網頁版，測試在 CultivationTests。
final class FormulasTests: XCTestCase {
    private let heightCm: Double = 174

    // MARK: 體組成

    func test身高174體重70點4體脂14點2的FFMI是20點33() {
        let leanMassKg = 70.4 * (1 - 14.2 / 100)
        let ffmi = Formulas.ffmi(leanMassKg: leanMassKg, heightCm: heightCm)
        XCTAssertEqual(ffmi, 20.33, accuracy: 0.005)
        XCTAssertEqual(ffmi, 20.328852160126836, accuracy: 1e-9)
    }

    func test去脂體重反推回FFMI會是同一個數字() {
        let leanMassKg = Formulas.leanFor(ffmi: 20.5, heightCm: heightCm)
        let ffmi = Formulas.ffmi(leanMassKg: leanMassKg, heightCm: heightCm)
        XCTAssertEqual(ffmi, 20.5, accuracy: 1e-9)
    }

    func test體脂秤有給去脂體重就直接用() {
        let measurement = MeasurementEntry(
            id: "a", date: "2026-06-05", weightKg: 72, bodyFatPercent: 14, leanMassKg: 62.5
        )
        XCTAssertEqual(Formulas.leanOf(measurement), 62.5)
    }

    func test沒給去脂體重就用體重和體脂率算() {
        let measurement = MeasurementEntry(
            id: "a", date: "2026-06-05", weightKg: 72, bodyFatPercent: 14
        )
        XCTAssertEqual(Formulas.leanOf(measurement), 61.92, accuracy: 1e-9)
    }

    // MARK: 天數

    func test二月28到三月1在閏年是2天() throws {
        XCTAssertEqual(try Formulas.daysBetween("2024-02-28", "2024-03-01"), 2)
    }

    func test跨年的前後兩天差1天() throws {
        XCTAssertEqual(try Formulas.daysBetween("2025-12-31", "2026-01-01"), 1)
    }

    func test日期倒過來天數差是負的() throws {
        XCTAssertEqual(try Formulas.daysBetween("2026-03-01", "2026-01-01"), -59)
    }

    func test日期用斜線寫會被擋下來() {
        XCTAssertThrowsError(try Formulas.daysBetween("2026/03/01", "2026-03-02")) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }

    func test不存在的日子會被擋下來() {
        XCTAssertThrowsError(try Formulas.daysBetween("2026-02-30", "2026-03-02"))
        XCTAssertThrowsError(try Formulas.daysBetween("2026-13-01", "2026-03-02"))
        XCTAssertThrowsError(try Formulas.daysBetween("2025-02-29", "2026-03-02"))
    }

    func test59天寫成59天() {
        XCTAssertEqual(Formulas.durTxt(days: 59), "59 天")
    }

    func test60天寫成2個月() {
        XCTAssertEqual(Formulas.durTxt(days: 60), "2 個月")
    }

    func test75天寫成3個月() {
        XCTAssertEqual(Formulas.durTxt(days: 75), "3 個月")
    }

    func test365天寫成1年() {
        XCTAssertEqual(Formulas.durTxt(days: 365), "1 年")
    }

    func test400天寫成1年1個月() {
        XCTAssertEqual(Formulas.durTxt(days: 400), "1 年 1 個月")
    }

    func test同一天的兩筆量測照建立時間排先後() {
        let later = MeasurementEntry(
            id: "b", date: "2026-03-05", weightKg: 71, bodyFatPercent: 15, createdAtMs: 9
        )
        let earlier = MeasurementEntry(
            id: "a", date: "2026-03-05", weightKg: 70, bodyFatPercent: 15, createdAtMs: 2
        )
        XCTAssertEqual(Formulas.byDate([later, earlier]).map(\.id), ["a", "b"])
    }
}
