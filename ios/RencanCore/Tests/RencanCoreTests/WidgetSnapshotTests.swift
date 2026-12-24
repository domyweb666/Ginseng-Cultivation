import XCTest

@testable import RencanCore

// 小工具的快照（組塊 G，PRD S19、S20）。假資料跟 SiriReplyTests、DigestTests 同一組：
// 身高 174 的男性，體重 70.4、體脂 14.2% 的體魄是 514：築基後期，離金丹初期還差 286 修為。
// 今天固定 2026-03-11（星期三），那一週的星期一是 2026-03-09。

private func weighing(
    _ kg: Double, bodyFat: Double, on date: String, leanMassKg: Double? = nil
) -> MeasurementEntry {
    MeasurementEntry(
        id: date, date: date, weightKg: kg, bodyFatPercent: bodyFat, leanMassKg: leanMassKg
    )
}

private func squat(on date: String, tag: String = "") -> LiftEntry {
    LiftEntry(id: date + tag, date: date, move: .squat, kg: 60, reps: 5, sets: 1)
}

/// 從 2022-01-01 起連續 count 天的日期字串：拿來堆道行。體魄最多 6214，光靠量測到不了飛升。
private func dailyDates(_ count: Int) -> [String] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
    let start = DateComponents(calendar: calendar, year: 2022, month: 1, day: 1).date ?? Date()
    return (0..<count).map { offset in
        let date = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0
        )
    }
}

final class WidgetSnapshotTests: XCTestCase {
    private let today = "2026-03-11"

    private func snapshot(
        measurements: [MeasurementEntry] = [], lifts: [LiftEntry] = [],
        heightCm: Double? = 174, sex: Sex? = .male
    ) throws -> WidgetSnapshot {
        let digest = try Digest(
            measurements: measurements, lifts: lifts, heightCm: heightCm, sex: sex, today: today
        )
        return try WidgetSnapshot(digest: digest, updatedAtMs: 1_000)
    }

    // MARK: 境界

    func test抄出境界期別與還差多少修為() throws {
        let made = try snapshot(measurements: [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")])
        XCTAssertEqual(made.realmName, "築基")
        XCTAssertEqual(made.stageName, "後期")
        XCTAssertEqual(made.realmText, "築基後期")
        XCTAssertFalse(made.isUnstable)
        XCTAssertEqual(made.nextLabel, "金丹初期")
        XCTAssertEqual(made.pointsToNext, 286)
        XCTAssertEqual(made.detailText, "離金丹初期還差 286 修為")
        XCTAssertEqual(made.detailLines, ["離金丹初期", "還差 286 修為"])
        XCTAssertEqual(made.updatedAtMs, 1_000)
    }

    func test跟Siri講的是同一個境界與同一個差距() throws {
        // 73 公斤 15%：去脂 62.05，FFMI 20.8728，體魄 772，離金丹初期的 800 還差 28
        let measurements = [weighing(73, bodyFat: 15, on: "2026-03-05")]
        let digest = try Digest(
            measurements: measurements, lifts: [], heightCm: 174, sex: .male, today: today
        )
        let made = try WidgetSnapshot(digest: digest, updatedAtMs: 0)
        XCTAssertEqual(made.realmText, digest.realm?.standing.label)
        XCTAssertEqual(made.pointsToNext, digest.realm?.gap?.pointsNeeded)
        XCTAssertEqual(made.detailText, "離金丹初期還差 28 修為")
    }

    func test一筆紀錄都沒有是尚未入道() throws {
        let made = try snapshot()
        XCTAssertNil(made.realmName)
        XCTAssertNil(made.stageName)
        XCTAssertNil(made.pointsToNext)
        XCTAssertEqual(made.realmText, "還沒入道")
        XCTAssertEqual(made.detailText, "先量一次體組成")
    }

    func test只記修煉沒量過也有境界() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-09"), squat(on: "2026-03-11")])
        XCTAssertEqual(made.realmText, "築基初期")
        XCTAssertEqual(made.detailLines, ["離築基中期", "還差 40 修為"])
    }

    func test沒填身高或性別但量過照樣有境界() throws {
        let measurements = [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")]
        let noHeight = try snapshot(measurements: measurements, heightCm: nil)
        let noSex = try snapshot(measurements: measurements, sex: nil)
        XCTAssertEqual(noHeight.realmText, "築基初期")
        XCTAssertEqual(noSex.realmText, "築基初期")
        XCTAssertEqual(noSex.detailText, "離築基中期還差 60 修為")
    }

    func test體脂24是根基不穩境界照算() throws {
        let made = try snapshot(measurements: [weighing(80, bodyFat: 24, on: "2026-03-05")])
        XCTAssertEqual(made.realmText, "築基初期")
        XCTAssertTrue(made.isUnstable)
        XCTAssertEqual(made.pointsToNext, 60)
        XCTAssertEqual(made.detailText, "根基不穩，體脂降下來體魄才算")
        XCTAssertEqual(made.detailLines, ["根基不穩", "體脂降下來體魄才算"])
    }

    func test飛升後期沒有下一期() throws {
        // 去脂 325：體魄封頂 6214；再加 1500 天道行 15000，過了飛升後期的 21000
        let top = weighing(400, bodyFat: 11, on: "2026-03-05", leanMassKg: 325)
        let lifts = dailyDates(1500).map { squat(on: $0) }
        let made = try snapshot(measurements: [top], lifts: lifts)
        XCTAssertEqual(made.realmText, "飛升後期")
        XCTAssertNil(made.nextLabel)
        XCTAssertNil(made.pointsToNext)
        XCTAssertEqual(made.detailText, "已經是最高的一期")
    }

    // MARK: 本週天數

    func test只帶這一週的日期同一天記兩筆算一天() throws {
        let lastWeek = [squat(on: "2026-03-08")]
        let monday = [squat(on: "2026-03-09"), squat(on: "2026-03-09", tag: "b")]
        let made = try snapshot(lifts: lastWeek + monday + [squat(on: "2026-03-11")])
        XCTAssertEqual(made.weekDays, ["2026-03-09", "2026-03-11"])
        XCTAssertEqual(try made.weekCount(today: today), 2)
    }

    func test快照的本週天數跟境界頁那一格一樣() throws {
        let lifts = [squat(on: "2026-03-02"), squat(on: "2026-03-10"), squat(on: "2026-03-11")]
        let digest = try Digest(
            measurements: [], lifts: lifts, heightCm: 174, sex: .male, today: today
        )
        let made = try WidgetSnapshot(digest: digest, updatedAtMs: 0)
        XCTAssertEqual(try made.weekCount(today: today), digest.weekCount)
    }

    func test同一週裡過幾天再看天數不變() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-09"), squat(on: "2026-03-11")])
        XCTAssertEqual(try made.weekCount(today: "2026-03-15"), 2)
    }

    func test跨到下一週沒打開app天數歸零() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-09"), squat(on: "2026-03-11")])
        XCTAssertEqual(try made.weekCount(today: "2026-03-16"), 0)
    }

    func test沒有修煉是0天() throws {
        XCTAssertEqual(try snapshot().weekCount(today: today), 0)
    }

    func test今天的日期壞掉會丟錯不會當成0天() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-09")])
        XCTAssertThrowsError(try made.weekCount(today: "2026/03/11")) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }

    // MARK: 本週 0 天換成累計

    private func count(_ caption: String, _ days: Int) -> WidgetDayCount {
        WidgetDayCount(caption: caption, days: days)
    }

    func test這一週練過寫本週() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-02"), squat(on: "2026-03-09")])
        XCTAssertEqual(try made.dayCount(today: today), count("本週", 1))
    }

    func test這一週還沒練以前練過寫累計() throws {
        let made = try snapshot(lifts: [squat(on: "2026-03-02"), squat(on: "2026-02-01")])
        XCTAssertEqual(made.trainDays, 2)
        XCTAssertEqual(try made.dayCount(today: today), count("一共", 2))
    }

    func test跨到下一週沒打開app自己從本週換成累計() throws {
        let lifts = [squat(on: "2026-03-02"), squat(on: "2026-03-09"), squat(on: "2026-03-11")]
        let made = try snapshot(lifts: lifts)
        XCTAssertEqual(try made.dayCount(today: "2026-03-15"), count("本週", 2))
        XCTAssertEqual(try made.dayCount(today: "2026-03-16"), count("一共", 3))
    }

    func test從沒修煉過照舊寫本週0天() throws {
        XCTAssertEqual(try snapshot().dayCount(today: today), count("本週", 0))
        XCTAssertEqual(try WidgetSnapshot.empty.dayCount(today: today), count("本週", 0))
    }

    func test舊版快照沒有累計照樣讀得進來照舊寫本週() throws {
        let old = #"{"isUnstable":false,"weekDays":["2026-03-09"],"updatedAtMs":1000}"#
        let made = try WidgetSnapshot.decode(Data(old.utf8))
        XCTAssertNil(made.trainDays)
        XCTAssertEqual(try made.dayCount(today: today), count("本週", 1))
        XCTAssertEqual(try made.dayCount(today: "2026-03-16"), count("本週", 0))
    }

    // MARK: 存與讀

    func test修為制的快照換了一格放不會讀到舊版那一份() {
        XCTAssertEqual(WidgetSnapshot.storageKey, "widgetSnapshot.v2")
    }

    func test舊版帶公斤數的內容就算讀到也不會丟錯() throws {
        let head = #"{"realmName":"煉氣","stageName":"中期","isUnstable":false,"#
        let tail = #""nextLabel":"煉氣後期","kgToNext":0.5,"weekDays":[],"updatedAtMs":1000}"#
        let old = head + tail
        let made = try WidgetSnapshot.decode(Data(old.utf8))
        XCTAssertNil(made.pointsToNext)
        XCTAssertNil(made.trainDays)
    }

    func test存下去再讀回來一模一樣() throws {
        let lifts = [squat(on: "2026-03-09"), squat(on: "2026-03-11")]
        let made = try snapshot(
            measurements: [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")], lifts: lifts
        )
        XCTAssertEqual(try WidgetSnapshot.decode(made.encoded()), made)
    }

    func test快照裡沒有體重體脂與FFMI() throws {
        let made = try snapshot(measurements: [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")])
        let text = try XCTUnwrap(String(data: made.encoded(), encoding: .utf8))
        XCTAssertFalse(text.contains("70.4"))
        XCTAssertFalse(text.contains("14.2"))
        XCTAssertFalse(text.contains("20.3"))
    }

    func test讀不懂的內容會丟錯() {
        XCTAssertThrowsError(try WidgetSnapshot.decode(Data("不是快照".utf8)))
    }

    func test沒有快照時用的那一份是尚未入道0天() throws {
        XCTAssertEqual(WidgetSnapshot.empty.realmText, "還沒入道")
        XCTAssertEqual(try WidgetSnapshot.empty.weekCount(today: today), 0)
    }

    func testAppGroup代號跟entitlements寫的一樣() {
        XCTAssertEqual(WidgetSnapshot.appGroupID, "group.org.domyweb.rencan")
    }
}
