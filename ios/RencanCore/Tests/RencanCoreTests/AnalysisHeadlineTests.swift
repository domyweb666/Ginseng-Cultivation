import XCTest

@testable import RencanCore

// 分析頁第一層四張結論卡上的字（AnalysisHeadline.swift，2026-12-23 介面重排）。
// 身高 174 的男性，體重 70 公斤。今天預設 2026-12-15（週二），這一週從 12-14（一）算到 12-20（日）。
// 深蹲門檻 0.75／1.0／1.25／1.5／2.0 倍體重：100 公斤 5 下推估 116.67 公斤，1.67 倍是圓滿；
// 40 公斤 5 下推估 46.67 公斤，0.67 倍還沒入門。
// 臥推門檻 0.5／0.75／1.0／1.25／1.5：50 公斤 5 下推估 58.33 公斤，0.83 倍是小成。

private let tuesday = "2026-12-15"

private func weighing(on date: String = "2026-01-01") -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: 70, bodyFatPercent: 15)
}

private func lift(_ move: MoveKey, _ kg: Double, on date: String) -> LiftEntry {
    LiftEntry(id: date + move.rawValue, date: date, move: move, kg: kg, reps: 5, sets: 3)
}

private func digest(
    _ lifts: [LiftEntry], measurements: [MeasurementEntry] = [weighing()], today: String = tuesday
) throws -> Digest {
    try Digest(measurements: measurements, lifts: lifts, heightCm: 174, sex: .male, today: today)
}

private func headline(
    _ lifts: [LiftEntry], measurements: [MeasurementEntry] = [weighing()], today: String = tuesday
) throws -> AnalysisHeadline {
    try AnalysisHeadline(digest: digest(lifts, measurements: measurements, today: today))
}

/// 一張練過、算得出等級的功法卡，等級直接給。
private func card(_ move: Move, level: Int) -> MoveCard {
    let entry = lift(move.key, 60, on: "2026-12-01")
    let calc = LiftCalc(
        move: move, estimatedOneRepMaxKg: 70, ratio: 1, bodyweightKg: 70, lift: entry
    )
    return MoveCard(
        move: move, best: calc, hasRecords: true, level: level, kgToNextLevel: nil,
        countToNextLevel: nil, history: [70], score: Double(level)
    )
}

final class AnalysisHeadlineGongTests: XCTestCase {
    func test沒練過寫還沒練過任何一門() throws {
        let gong = try headline([]).gong
        XCTAssertEqual(gong.conclusion, "還沒練過任何一門")
        XCTAssertEqual(gong.detail, "看 \(Tables.moves.count) 門功法有哪些")
    }

    func test練過兩門寫幾門與最高那一階() throws {
        let lifts = [lift(.squat, 100, on: "2026-12-01"), lift(.bench, 50, on: "2026-12-01")]
        let gong = try headline(lifts).gong
        XCTAssertEqual(gong.conclusion, "練過 2 門，最高到圓滿")
        XCTAssertEqual(gong.detail, "還有 \(Tables.moves.count - 2) 門沒練過")
    }

    func test同一門記好幾筆只算一門() throws {
        let lifts = [lift(.bench, 50, on: "2026-12-01"), lift(.bench, 50, on: "2026-12-02")]
        XCTAssertEqual(try headline(lifts).gong.conclusion, "練過 1 門，最高到小成")
    }

    func test練過但還沒過入門寫還沒到入門() throws {
        let gong = try headline([lift(.squat, 40, on: "2026-12-01")]).gong
        XCTAssertEqual(gong.conclusion, "練過 1 門，還沒到入門")
    }

    func test沒量過體重不講等級() throws {
        let gong = try headline([lift(.squat, 100, on: "2026-12-01")], measurements: []).gong
        XCTAssertEqual(gong.conclusion, "練過 1 門")
        XCTAssertEqual(gong.detail, "先量一次體重，才算得出等級")
    }

    func test每一門都練過寫最低那一階有幾門() {
        let moves = Tables.moves
        // 前兩門入門，其他都是小成
        let cards = moves.enumerated().map { card($0.element, level: $0.offset < 2 ? 1 : 2) }
        let gong = AnalysisHeadline.gong(cards)
        XCTAssertEqual(gong.conclusion, "練過 \(moves.count) 門，最高到小成")
        XCTAssertEqual(gong.detail, "有 2 門還在入門")
    }

    func test每一門都到化境() {
        let top = Tables.levelNames.count - 1
        let gong = AnalysisHeadline.gong(Tables.moves.map { card($0, level: top) })
        XCTAssertEqual(gong.conclusion, "練過 \(Tables.moves.count) 門，最高到化境")
        XCTAssertEqual(gong.detail, "每一門都到化境")
    }
}

final class AnalysisHeadlineRealmTests: XCTestCase {
    func test還沒有境界() throws {
        let realm = try headline([], measurements: []).realm
        XCTAssertEqual(realm.conclusion, "還沒有境界")
        XCTAssertEqual(realm.detail, "記一筆修煉或量一次體組成就有")
    }

    func test有境界寫期別與往下一期走了幾成() throws {
        // 跟 DigestTests 同一筆量測：修為 514，築基後期（300 到 800）走了 42.8%，四捨五入寫 43
        let measurement = MeasurementEntry(
            id: "a", date: "2026-03-05", weightKg: 70.4, bodyFatPercent: 14.2
        )
        let realm = try headline([], measurements: [measurement], today: "2026-03-11").realm
        XCTAssertEqual(realm.conclusion, "築基後期，往金丹初期走了 43%")
        XCTAssertEqual(realm.detail, "變化、突破紀錄、天梯")
    }

    func test只記修煉沒量過就不寫走勢() throws {
        let summary = try digest([lift(.squat, 100, on: "2026-12-01")], measurements: [])
        let label = try XCTUnwrap(summary.realm).standing.label
        let realm = try AnalysisHeadline(digest: summary).realm
        XCTAssertTrue(realm.conclusion.hasPrefix(label + "，往"), realm.conclusion)
        XCTAssertEqual(realm.detail, "突破紀錄、天梯")
    }

    func test最後一期寫已是最高一期() {
        let lastRealm = Tables.realms.count - 1
        let lastStage = Tables.stages.count - 1
        let standing = RealmStanding(
            realmIndex: lastRealm, stageIndex: lastStage, nextPoints: nil, fromPoints: 0
        )
        let top = RealmDigest(
            standing: standing,
            cultivation: Cultivation(dayPoints: 0, movePoints: 0, physiquePoints: 0), gap: nil,
            stagePercent: 100
        )
        let realm = AnalysisHeadline.realm(top, hasTrend: true)
        XCTAssertEqual(realm.conclusion, "飛升後期，已經是最高一期")
    }
}

final class AnalysisHeadlineDaysTests: XCTestCase {
    private let noMarks = Array(repeating: false, count: 7)

    func test沒練過寫還沒開始修煉() throws {
        let result = try headline([])
        XCTAssertEqual(result.days.conclusion, "還沒開始修煉")
        XCTAssertEqual(result.weekMarks, noMarks)
    }

    func test這週練過寫這週與累計() throws {
        let earlier = [lift(.squat, 100, on: "2026-12-01"), lift(.squat, 100, on: "2026-12-14")]
        let sameDay = [lift(.squat, 100, on: "2026-12-15"), lift(.bench, 50, on: "2026-12-15")]
        let result = try headline(earlier + sameDay)
        XCTAssertEqual(result.days.conclusion, "這週 2 天，一共 3 天")
        XCTAssertEqual(result.days.detail, "最近練了什麼")
        XCTAssertEqual(result.weekMarks, [true, true, false, false, false, false, false])
    }

    func test這週沒練只寫累計不寫這週零天() throws {
        // 12-13 是上週日，不算這一週
        let lifts = [lift(.squat, 100, on: "2026-12-01"), lift(.squat, 100, on: "2026-12-13")]
        let result = try headline(lifts)
        XCTAssertEqual(result.days.conclusion, "一共 2 天")
        XCTAssertEqual(result.weekMarks, noMarks)
    }

    func test週日那天是最後一格() throws {
        let lifts = [lift(.squat, 100, on: "2026-12-14"), lift(.squat, 100, on: "2026-12-20")]
        let result = try headline(lifts, today: "2026-12-20")
        XCTAssertEqual(result.days.conclusion, "這週 2 天，一共 2 天")
        XCTAssertEqual(result.weekMarks, [true, false, false, false, false, false, true])
    }

    func test日期壞掉往上丟不吞() {
        XCTAssertThrowsError(try AnalysisHeadline.weekMarks(days: ["2026-12-15"], today: "壞的"))
    }
}

final class AnalysisHeadlineAchievementTests: XCTestCase {
    func test一張都沒拿到() {
        let result = AnalysisHeadline.achievements(earnedCount: 0, newCount: 0)
        XCTAssertEqual(result.conclusion, "還沒拿到成就")
        XCTAssertEqual(result.detail, "看所有成就")
    }

    func test拿到的都看過只寫拿到幾張() {
        let result = AnalysisHeadline.achievements(earnedCount: 6, newCount: 0)
        XCTAssertEqual(result.conclusion, "拿到 6 張")
    }

    func test有還沒看過的寫有幾張新的() {
        let result = AnalysisHeadline.achievements(earnedCount: 6, newCount: 1)
        XCTAssertEqual(result.conclusion, "拿到 6 張，有 1 張新的")
    }
}
