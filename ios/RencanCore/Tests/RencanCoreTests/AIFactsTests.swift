import XCTest

@testable import RencanCore

// 送給 AI 的資料（AIFacts.swift，AI 訂閱版規劃第二節）。這份測試的用意是守住白名單：
// 整份 JSON 的鍵名要跟下面那幾串一字不差，體重、體脂、去脂體重、FFMI、身高、性別、道號一個都不能出現。
// 今天 2026-12-15（週二），週報看 12-07（一）到 12-13（日）。
// 體重 73.4、體脂 17.9、去脂 60.3、記錄當下的體重快照 81.7：挑別的地方不會出現的數字，
// 才能在 JSON 字串裡找它們有沒有漏出去。
// 多行陣列 swift-format 要尾逗號、SwiftLint 不准，所以多筆的清單都寫成單行或 entries(...)。

private let tuesday = "2026-12-15"
private let goldenCore = Tables.realms[1]

private let body = [
    MeasurementEntry(
        id: "m1", date: "2026-01-01", weightKg: 73.4, bodyFatPercent: 17.9, leanMassKg: 60.3
    )
]

// 白名單：每一層的鍵名。改這裡等於改送給 AI 的東西，先改規劃第二節。
private let weekKeys = ["weekStart", "weekEnd", "kind", "trainDays", "previousTrainDays"]
private let weekMoreKeys = ["moveCount", "records", "finding", "nextStep", "lastTrainedDate"]
private let weekLastKeys = ["comeback", "realm"]
private let moveKeys = ["name", "artName", "group", "unit"]
private let liftKeys = ["date", "kg", "reps", "sets"]
private let recordKeys = ["move", "previousBestKg", "weekBestKg", "gainKg", "lift"]
private let findingKeys = ["type", "move", "lastLift", "pushLifts", "pullLifts"]
private let stepKeys = ["type", "move", "lift", "group"]
private let comebackKeys = ["move", "lastLift", "suggestedKg", "suggestedCount"]
private let realmKeys = ["name", "plainNote"]
private let historyKeys = ["move", "recentLifts"]
private let keyGroups = [weekKeys, weekMoreKeys, weekLastKeys, moveKeys, liftKeys, recordKeys]
private let moreKeyGroups = [findingKeys, stepKeys, comebackKeys, realmKeys, historyKeys]
private let allowedKeys = Set((keyGroups + moreKeyGroups).joined())

private func lift(
    _ move: MoveKey, _ kg: Double, reps: Int = 5, on date: String, at time: Int = 0
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(time), date: date, move: move, kg: kg, reps: reps,
        sets: 3, bodyweightKg: 81.7, createdAtMs: time
    )
}

private func entries(_ lifts: LiftEntry...) -> [LiftEntry] {
    lifts
}

/// 深蹲以前 95 × 5、這週 100 × 5 破紀錄；臥推、划船這週第一次碰。三天，完整版。
private let recordWeek = entries(
    lift(.squat, 95, on: "2026-11-20"), lift(.squat, 100, on: "2026-12-08"),
    lift(.bench, 60, on: "2026-12-09"), lift(.row, 60, on: "2026-12-10")
)
/// 引體向上以前加 10 公斤、這週加 15 公斤，破紀錄。
private let pullWeek = entries(lift(.pull, 10, on: "2026-11-20"), lift(.pull, 15, on: "2026-12-08"))
/// 硬舉記過三筆、最後一筆 11-01，到週日滿 42 天沒碰；這週只練一天深蹲。
private let staleWeek = entries(
    lift(.dead, 60, on: "2026-10-01"), lift(.dead, 60, on: "2026-10-02"),
    lift(.dead, 60, on: "2026-11-01"), lift(.squat, 60, on: "2026-12-08")
)
/// 這週臥推兩筆、拉零筆，拉的一門都沒練過。
private let lopsidedWeek = entries(
    lift(.bench, 60, on: "2026-12-08"), lift(.bench, 60, on: "2026-12-09", at: 1)
)
/// 這週一筆深蹲，以前沒練過：持平。
private let steadyWeek = entries(lift(.squat, 60, on: "2026-12-08"))
/// 最後一次 11-20，這週 0 天：回來版。
private let restWeek = entries(lift(.squat, 60, on: "2026-11-20"))
/// 六種週合起來，每個鍵都會出現。
private let scenarios = [recordWeek, pullWeek, staleWeek, lopsidedWeek, steadyWeek, restWeek]

private func facts(_ lifts: [LiftEntry]) throws -> AIWeeklyFacts {
    let report = try XCTUnwrap(
        WeeklyReporter.report(lifts: lifts, measurements: body, today: tuesday)
    )
    return try AIFacts.weekly(report, realm: goldenCore)
}

private func json(_ data: Data) throws -> Any {
    try JSONSerialization.jsonObject(with: data)
}

/// 每一層的鍵名收成一包。
private func keys(in value: Any) -> Set<String> {
    if let object = value as? [String: Any] {
        return object.reduce(into: Set(object.keys)) { $0.formUnion(keys(in: $1.value)) }
    }
    if let array = value as? [Any] {
        return array.reduce(into: Set<String>()) { $0.formUnion(keys(in: $1)) }
    }
    return []
}

private func move(_ key: MoveKey) throws -> Move {
    try XCTUnwrap(Tables.moves.first { $0.key == key })
}

final class AIFactsAllowedKeysTests: XCTestCase {
    func test整份JSON的鍵名就是白名單() throws {
        var seen = Set<String>()
        for lifts in scenarios {
            try seen.formUnion(keys(in: json(facts(lifts).encoded())))
        }
        let history = try AIFacts.moveHistory(move(.squat), lifts: recordWeek)
        try seen.formUnion(keys(in: json(history.encoded())))
        XCTAssertEqual(seen, allowedKeys)
    }

    func test沒有體組成身高性別道號紀錄編號的鍵() throws {
        let banned = ["weight", "fat", "lean", "ffmi", "height", "sex", "gender", "dao", "id"]
        for lifts in scenarios {
            for key in try keys(in: json(facts(lifts).encoded())) {
                let lowered = key.lowercased()
                XCTAssertFalse(banned.contains { lowered.contains($0) }, key)
                XCTAssertFalse(lowered.hasPrefix("created"), key)
            }
        }
    }

    func test體重體脂去脂與體重快照的數字不會出現() throws {
        var texts: [String] = []
        for lifts in scenarios {
            try texts.append(XCTUnwrap(String(bytes: facts(lifts).encoded(), encoding: .utf8)))
        }
        let history = try AIFacts.moveHistory(move(.pull), lifts: pullWeek)
        try texts.append(XCTUnwrap(String(bytes: history.encoded(), encoding: .utf8)))
        for text in texts {
            for secret in ["73.4", "17.9", "60.3", "81.7"] {
                XCTAssertFalse(text.contains(secret), secret + " 出現在 " + text)
            }
        }
    }

    func test引體向上破紀錄只送那一筆不送推估最大() throws {
        let result = try facts(pullWeek)
        let record = try XCTUnwrap(result.records.first)
        XCTAssertEqual(record.move.name, "引體向上")
        XCTAssertNil(record.previousBestKg)
        XCTAssertNil(record.weekBestKg)
        XCTAssertNil(record.gainKg)
        XCTAssertEqual(record.lift, AILift(date: "2026-12-08", kg: 15, reps: 5, sets: 3))
        let sentKeys = try keys(in: json(result.encoded()))
        XCTAssertFalse(sentKeys.contains("weekBestKg"))
    }
}

final class AIFactsContentTests: XCTestCase {
    func test深蹲破紀錄推估最大四捨五入到小數一位() throws {
        // 95 ×（1 + 5 ÷ 30）= 110.83；100 × 同樣 = 116.67；差 5.9（用四捨五入後的兩個數相減）
        let result = try facts(recordWeek)
        XCTAssertEqual(result.kind, "full")
        XCTAssertEqual(result.trainDays, 3)
        XCTAssertEqual(result.moveCount, 3)
        XCTAssertEqual(result.finding.type, "records")
        let record = try XCTUnwrap(result.records.first)
        let squat = AIMove(name: "深蹲", artName: "坐馬樁", group: "腿", unit: "load")
        XCTAssertEqual(record.move, squat)
        XCTAssertEqual(record.previousBestKg, 110.8)
        XCTAssertEqual(record.weekBestKg, 116.7)
        XCTAssertEqual(record.gainKg, 5.9)
        XCTAssertEqual(result.nextStep?.type, "holdWeight")
        XCTAssertEqual(result.nextStep?.move, squat)
    }

    func test境界只給名字與白話那句() throws {
        let result = try facts(steadyWeek)
        XCTAssertEqual(result.realm, AIRealm(name: "金丹", plainNote: "看得出有在練"))
        XCTAssertEqual(result.nextStep?.type, "addLittle")
    }

    func test好久沒碰帶那門與最後一筆() throws {
        let result = try facts(staleWeek)
        XCTAssertEqual(result.kind, "short")
        XCTAssertEqual(result.finding.type, "untouched")
        XCTAssertEqual(result.finding.move?.name, "硬舉")
        XCTAssertEqual(result.finding.lastLift?.date, "2026-11-01")
        XCTAssertEqual(result.nextStep?.type, "resume")
    }

    func test推拉失衡沒練過拉就請他試拉() throws {
        let result = try facts(lopsidedWeek)
        XCTAssertEqual(result.finding.type, "unbalanced")
        XCTAssertEqual(result.finding.pushLifts, 2)
        XCTAssertEqual(result.finding.pullLifts, 0)
        let tryPull = AINextStep(type: "tryGroup", move: nil, lift: nil, group: "拉")
        XCTAssertEqual(result.nextStep, tryPull)
    }

    func test回來那週帶上次那門與上次哪天沒有下週一步() throws {
        let result = try facts(restWeek)
        XCTAssertEqual(result.kind, "comeback")
        XCTAssertEqual(result.trainDays, 0)
        XCTAssertNil(result.nextStep)
        XCTAssertEqual(result.lastTrainedDate, "2026-11-20")
        // 60 × 0.9 = 54，往下取到 2.5 的倍數是 52.5
        let item = try XCTUnwrap(result.comeback.first)
        XCTAssertEqual(item.suggestedKg, 52.5)
        XCTAssertEqual(item.suggestedCount, 5)
    }
}

final class AIMoveHistoryTests: XCTestCase {
    func test只帶那門最近八筆新的在前() throws {
        var lifts = (1...10).map { day in
            lift(.squat, Double(50 + day), on: "2026-12-" + (day < 10 ? "0" : "") + String(day))
        }
        lifts.append(lift(.bench, 40, on: "2026-12-11"))
        let result = try AIFacts.moveHistory(move(.squat), lifts: lifts)
        XCTAssertEqual(result.move.artName, "坐馬樁")
        XCTAssertEqual(result.recentLifts.count, Tables.aiRecentLiftCount)
        XCTAssertEqual(result.recentLifts.first?.date, "2026-12-10")
        XCTAssertEqual(result.recentLifts.last?.date, "2026-12-03")
    }

    func test同一天後記的在前() throws {
        let sameDay = entries(
            lift(.squat, 60, on: "2026-12-08", at: 1), lift(.squat, 70, on: "2026-12-08", at: 2)
        )
        let result = try AIFacts.moveHistory(move(.squat), lifts: sameDay)
        XCTAssertEqual(result.recentLifts.map(\.kg), [70, 60])
    }

    func test日期壞掉丟錯() throws {
        let broken = [lift(.squat, 60, on: "2026-13-40")]
        XCTAssertThrowsError(try AIFacts.moveHistory(move(.squat), lifts: broken)) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }

    func test沒記過那門是空的() throws {
        let result = try AIFacts.moveHistory(move(.plank), lifts: recordWeek)
        XCTAssertEqual(result.recentLifts, [])
        XCTAssertEqual(result.move.unit, "seconds")
    }
}
