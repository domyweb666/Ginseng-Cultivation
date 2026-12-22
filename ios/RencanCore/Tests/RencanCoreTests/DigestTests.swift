import XCTest

@testable import RencanCore

// 畫面摘要（Digest）：境界頁、分析頁、小工具、Siri 顯示的數字都從這裡拿。
// 身高 174 的男性。體重 70.4、體脂 14.2%：FFMI 20.3289，贏過 40.2% 的人，體魄 514，
// 只量過這一次、沒練過的話修為就是 514，築基後期（300 到 800）。算式在 CultivationTests 檔頭。

private func weighing(_ kg: Double, bodyFat: Double, on date: String) -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: kg, bodyFatPercent: bodyFat)
}

private func lift(
    _ move: MoveKey, kg: Double, reps: Int, on date: String, id: String
) -> LiftEntry {
    LiftEntry(id: id, date: date, move: move, kg: kg, reps: reps, sets: 3)
}

/// 五筆修煉，分在四天；深蹲三筆、臥推一筆、引體向上一筆（跟 LiftTests 同一組）。
private func fiveLifts() -> [LiftEntry] {
    let first = lift(.squat, kg: 100, reps: 5, on: "2026-03-09", id: "a")
    let second = lift(.bench, kg: 60, reps: 5, on: "2026-03-09", id: "b")
    let third = lift(.squat, kg: 105, reps: 5, on: "2026-03-10", id: "c")
    let fourth = lift(.squat, kg: 110, reps: 1, on: "2026-03-01", id: "d")
    let fifth = lift(.pull, kg: 0, reps: 8, on: "2026-03-08", id: "e")
    return [first, second, third, fourth, fifth]
}

private func digest(
    _ measurements: [MeasurementEntry], _ lifts: [LiftEntry] = [], sex: Sex? = .male,
    heightCm: Double? = 174, today: String = "2026-03-11"
) throws -> Digest {
    try Digest(
        measurements: measurements, lifts: lifts, heightCm: heightCm, sex: sex, today: today
    )
}

final class DigestRealmTests: XCTestCase {
    func test境界修為還差多少與進度一次算好() throws {
        let result = try digest([weighing(70.4, bodyFat: 14.2, on: "2026-03-05")])
        let realm = try XCTUnwrap(result.realm)
        XCTAssertEqual(realm.standing.label, "築基後期")
        let expected = Cultivation(dayPoints: 0, movePoints: 0, physiquePoints: 514)
        XCTAssertEqual(realm.cultivation, expected)
        XCTAssertEqual(realm.gap, StageGap(nextLabel: "金丹初期", pointsNeeded: 286))
        // 築基後期從 300 到 800；514 走了 42.8%
        XCTAssertEqual(realm.stagePercent, 42.8, accuracy: 1e-9)
    }

    func test突破那天看得到的FFMI是那天或之前最近一次量測() throws {
        let earlier = weighing(70.4, bodyFat: 14.2, on: "2026-03-05")
        let later = weighing(72, bodyFat: 14, on: "2026-03-09")
        let result = try digest([earlier, later], fiveLifts())
        XCTAssertNil(result.ffmi(onOrBefore: "2026-03-01"), "第一次量測之前沒有 FFMI")
        let first = try XCTUnwrap(result.ffmiHistory.first?.ffmi)
        let second = try XCTUnwrap(result.ffmiHistory.last?.ffmi)
        XCTAssertEqual(result.ffmi(onOrBefore: "2026-03-05"), first)
        XCTAssertEqual(result.ffmi(onOrBefore: "2026-03-08"), first)
        XCTAssertEqual(result.ffmi(onOrBefore: "2026-03-10"), second)
    }

    func test最新一筆量測的體組成數字() throws {
        let result = try digest([weighing(70.4, bodyFat: 14.2, on: "2026-03-05")])
        let body = try XCTUnwrap(result.body)
        XCTAssertEqual(body.ffmi, 20.328852160126836, accuracy: 1e-9)
        XCTAssertEqual(body.leanMassKg, 60.4032, accuracy: 1e-9)
        XCTAssertEqual(body.gate, .stable)
        XCTAssertTrue(body.isStable)
    }

    func test體組成用的是日期最新的那一筆量測() throws {
        let older = weighing(72, bodyFat: 18, on: "2026-01-05")
        let newer = weighing(70.4, bodyFat: 14.2, on: "2026-03-05")
        let result = try digest([newer, older])
        XCTAssertEqual(result.body?.measurement.date, "2026-03-05")
    }

    func test修為三份加起來而且突破紀錄一天一天累加() throws {
        // 道行 4 天 40；深蹲圓滿 500、臥推小成 150、引體向上小成 150（DigestMoveTests 有算式）；體魄 514
        let result = try digest([weighing(70.4, bodyFat: 14.2, on: "2026-03-05")], fiveLifts())
        let realm = try XCTUnwrap(result.realm)
        let expected = Cultivation(dayPoints: 40, movePoints: 800, physiquePoints: 514)
        XCTAssertEqual(realm.cultivation, expected)
        XCTAssertEqual(realm.standing.label, "金丹中期")
        // 3/1 深蹲圓滿 510、3/5 加體魄 1024、3/9 加臥推到 1344；3/10 的 1354 還在同一期
        XCTAssertEqual(result.breakthroughs.map(\.label), ["築基後期", "金丹初期", "金丹中期"])
        XCTAssertEqual(result.breakthroughs.map(\.points), [510, 1024, 1344])
    }

    func test體脂24照樣有境界但那次不算進體魄標根基不穩() throws {
        let result = try digest([weighing(80, bodyFat: 24, on: "2026-03-05")])
        let body = try XCTUnwrap(result.body)
        XCTAssertEqual(body.gate, .unstable(overBy: 4))
        XCTAssertFalse(body.isStable)
        XCTAssertEqual(result.realm?.standing.label, "築基初期")
        XCTAssertEqual(result.realm?.cultivation.total, 0)
        XCTAssertEqual(result.breakthroughs.map(\.label), ["築基初期"])
    }

    func test男性體脂19是根基浮動9和15都是穩固() {
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 19, sex: .male), .wavering)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 9, sex: .male), .stable)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 15, sex: .male), .stable)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 20, sex: .male), .wavering)
    }

    func test女性體脂26是根基浮動16和22都是穩固28是不穩() {
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 26, sex: .female), .wavering)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 16, sex: .female), .stable)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 22, sex: .female), .stable)
        XCTAssertEqual(Formulas.bodyFatGate(bodyFatPercent: 28, sex: .female), .unstable(overBy: 1))
    }

    func test還沒填身高或還沒選性別時沒有體組成數字但有境界() throws {
        let measurements = [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")]
        XCTAssertNil(try digest(measurements, heightCm: nil).body)
        XCTAssertNil(try digest(measurements, sex: nil).body)
        XCTAssertEqual(try digest(measurements, heightCm: nil).realm?.standing.label, "築基初期")
        XCTAssertEqual(try digest(measurements, sex: nil).realm?.cultivation.total, 0)
        XCTAssertEqual(try digest(measurements, sex: nil).sect.title, "雜役弟子")
    }

    func test一筆紀錄都沒有時沒有境界宗門是雜役弟子() throws {
        let result = try digest([])
        XCTAssertNil(result.realm)
        XCTAssertNil(result.body)
        XCTAssertEqual(result.sect.title, "雜役弟子")
        XCTAssertEqual(result.ffmiHistory, [])
        XCTAssertEqual(result.breakthroughs, [])
    }

    func test只記修煉沒量過也有境界() throws {
        // 四天修煉、沒有體重：只有道行 40，築基初期，離築基中期還差 20
        let result = try digest([], fiveLifts())
        let realm = try XCTUnwrap(result.realm)
        XCTAssertEqual(realm.standing.label, "築基初期")
        XCTAssertEqual(realm.gap, StageGap(nextLabel: "築基中期", pointsNeeded: 20))
        XCTAssertNil(result.body)
    }

    func test宗門用修為算出來的大境界() throws {
        // 去脂 80：FFMI 26.80，超過參考表上限，體魄封頂 6214，元嬰後期；修煉 0 天所以是客卿
        let strong = MeasurementEntry(
            id: "a", date: "2026-03-05", weightKg: 90, bodyFatPercent: 11, leanMassKg: 80
        )
        let result = try digest([strong])
        XCTAssertEqual(result.realm?.standing.label, "元嬰後期")
        XCTAssertEqual(result.sect.title, "客卿")
    }

    func test女性的體魄查女性參考表() throws {
        // 身高 160、去脂 46：FFMI 19.2288，贏過 93.8% 的女生，體魄 2783，元嬰初期，離元嬰中期還差 617
        let measurement = MeasurementEntry(
            id: "a", date: "2026-03-05", weightKg: 60, bodyFatPercent: 23, leanMassKg: 46
        )
        let result = try digest([measurement], sex: .female, heightCm: 160)
        let realm = try XCTUnwrap(result.realm)
        XCTAssertEqual(realm.standing.label, "元嬰初期")
        XCTAssertEqual(realm.gap, StageGap(nextLabel: "元嬰中期", pointsNeeded: 617))
        XCTAssertEqual(try XCTUnwrap(result.body?.ffmi), 19.22875, accuracy: 1e-9)
        XCTAssertEqual(result.body?.gate, .stable)
    }

    func test突破紀錄帶著那天的修為而且走勢圖每筆量測一點() throws {
        let first = weighing(71, bodyFat: 18, on: "2026-02-05")
        let second = weighing(71, bodyFat: 14, on: "2026-03-05")
        let result = try digest([second, first])
        // 去脂 58.22：FFMI 19.6078，體魄 281。兩次平均 59.64：FFMI 20.0768，體魄 414
        XCTAssertEqual(result.breakthroughs.map(\.label), ["築基中期", "築基後期"])
        XCTAssertEqual(result.breakthroughs.map(\.points), [281, 414])
        XCTAssertEqual(result.ffmiHistory.map(\.date), ["2026-02-05", "2026-03-05"])
        XCTAssertEqual(result.ffmiHistory[0].ffmi, 19.60775293962214, accuracy: 1e-9)
    }

    func test走勢圖每一點帶著距第一次量測幾天() throws {
        // 隔一週和隔三個月要畫得不一樣寬，所以橫軸用天數，不用第幾次
        let first = weighing(71, bodyFat: 18, on: "2026-02-05")
        let weekLater = weighing(71, bodyFat: 18, on: "2026-02-12")
        let monthsLater = weighing(70.4, bodyFat: 14.2, on: "2026-05-12")
        let result = try digest([monthsLater, first, weekLater])
        XCTAssertEqual(result.ffmiHistory.map(\.dayOffset), [0, 7, 96])
    }

    func test量測的日期壞掉時走勢圖不會安靜算錯() {
        let good = weighing(71, bodyFat: 18, on: "2026-02-05")
        let bad = weighing(71, bodyFat: 18, on: "2026/03/05")
        XCTAssertThrowsError(try digest([good, bad])) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }

    func test日期壞掉時整份摘要丟錯誤不會安靜算錯() {
        let bad = lift(.squat, kg: 100, reps: 5, on: "2026/03/09", id: "x")
        XCTAssertThrowsError(try digest([], [bad])) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }
}

final class DigestMoveTests: XCTestCase {
    private let body = [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")]

    private func card(_ key: MoveKey, in result: Digest) throws -> MoveCard {
        try XCTUnwrap(result.moveCards.first { $0.move.key == key })
    }

    func test十九門功法各一張卡照表的順序() throws {
        let result = try digest(body, fiveLifts())
        XCTAssertEqual(result.moveCards.map(\.move.key), Tables.moves.map(\.key))
        XCTAssertEqual(result.moveCards.count, 19)
    }

    func test深蹲卡是比值最高那筆的等級與下一階還差幾公斤() throws {
        let squat = try card(.squat, in: try digest(body, fiveLifts()))
        XCTAssertEqual(squat.best?.lift.id, "c")
        XCTAssertEqual(squat.levelName, "圓滿")
        XCTAssertEqual(squat.nextLevelName, "化境")
        // 化境要 2.0 倍體重：2.0 × 70.4 − 122.5 = 18.3，無條件進位 19
        XCTAssertEqual(squat.kgToNextLevel, 19)
    }

    func test功法卡的走勢照日期排每筆一個估計1RM() throws {
        let squat = try card(.squat, in: try digest(body, fiveLifts()))
        XCTAssertEqual(squat.history.count, 3)
        XCTAssertEqual(squat.history[0], 110, accuracy: 1e-9)
        XCTAssertEqual(squat.history[1], 116.66666666666667, accuracy: 1e-9)
        XCTAssertEqual(squat.history[2], 122.50000000000001, accuracy: 1e-9)
    }

    func test差不到1公斤也寫再加1公斤() throws {
        // 臥推估計 1RM 70、體重 70.4：大成要 1.0 倍，還差 0.4，寫成 1
        let bench = try card(.bench, in: try digest(body, fiveLifts()))
        XCTAssertEqual(bench.levelName, "小成")
        XCTAssertEqual(bench.kgToNextLevel, 1)
    }

    func test沒記過的功法卡是未入門沒有最佳紀錄() throws {
        let dead = try card(.dead, in: try digest(body, fiveLifts()))
        XCTAssertFalse(dead.hasRecords)
        XCTAssertNil(dead.best)
        XCTAssertEqual(dead.levelName, "未入門")
        XCTAssertNil(dead.kgToNextLevel)
        XCTAssertEqual(dead.history, [])
    }

    func test有紀錄但沒量過體重的功法卡不算等級() throws {
        let squat = try card(.squat, in: try digest([], fiveLifts()))
        XCTAssertTrue(squat.hasRecords)
        XCTAssertNil(squat.best)
        XCTAssertEqual(squat.level, 0)
    }

    func test練到大成以上的功法有幾門() throws {
        XCTAssertEqual(try digest(body, fiveLifts()).accomplishedCount, 1)
    }

    func test這個月修煉幾天只算跟今天同一個月的() throws {
        XCTAssertEqual(try digest(body, fiveLifts()).monthCount, 4)
        XCTAssertEqual(try digest(body, fiveLifts(), today: "2026-04-02").monthCount, 0)
    }

    func test累計與本週天數跟公式算的一樣() throws {
        let result = try digest(body, fiveLifts())
        XCTAssertEqual(result.trainDays, 4)
        XCTAssertEqual(result.weekCount, 2)
    }

    func test每一筆修煉自己的等級() throws {
        let result = try digest(body, fiveLifts())
        XCTAssertEqual(result.level(of: fiveLifts()[0]), 4)
        XCTAssertEqual(result.level(of: fiveLifts()[1]), 2)
        XCTAssertNil(try digest([], fiveLifts()).level(of: fiveLifts()[0]))
    }

    func test記一筆的預覽體重72深蹲90公斤5下是大成再加3公斤升圓滿() throws {
        let squat = try XCTUnwrap(Tables.moves.first { $0.key == .squat })
        let found = Digest.preview(move: squat, kg: 90, reps: 5, bodyweightKg: 72, sex: .male)
        let preview = try XCTUnwrap(found)
        XCTAssertEqual(preview.estimatedOneRepMaxKg, 105, accuracy: 1e-9)
        XCTAssertEqual(preview.ratio, 1.4583333333333333, accuracy: 1e-9)
        XCTAssertEqual(preview.levelName, "大成")
        XCTAssertEqual(preview.nextLevelName, "圓滿")
        XCTAssertEqual(preview.kgToNextLevel, 3)
    }

    func test記一筆的預覽體重72引體向上徒手8下是小成再加5公斤升大成() throws {
        let pull = try XCTUnwrap(Tables.moves.first { $0.key == .pull })
        let found = Digest.preview(move: pull, kg: 0, reps: 8, bodyweightKg: 72, sex: .male)
        let preview = try XCTUnwrap(found)
        XCTAssertEqual(preview.estimatedOneRepMaxKg, 91.2, accuracy: 1e-9)
        XCTAssertEqual(preview.levelName, "小成")
        XCTAssertEqual(preview.kgToNextLevel, 5)
    }

    func test沒有體重時記一筆沒有預覽() throws {
        let squat = try XCTUnwrap(Tables.moves.first { $0.key == .squat })
        XCTAssertNil(Digest.preview(move: squat, kg: 90, reps: 5, bodyweightKg: 0, sex: .male))
    }

    func test離譜的重量不會讓還差幾公斤當掉() throws {
        let squat = try XCTUnwrap(Tables.moves.first { $0.key == .squat })
        let found = Digest.preview(move: squat, kg: 1e300, reps: 5, bodyweightKg: 72, sex: .male)
        XCTAssertNil(try XCTUnwrap(found).kgToNextLevel)
    }
}

/// 記一筆表單的手感層（2026-12-20）：等級刻度尺的位置、這一組會不會破紀錄。
final class DigestFeelTests: XCTestCase {
    private let body = [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")]

    private func preview(_ key: MoveKey, kg: Double, reps: Int) throws -> LiftPreview {
        let move = try XCTUnwrap(Tables.moves.first { $0.key == key })
        let found = Digest.preview(move: move, kg: kg, reps: reps, bodyweightKg: 70.4, sex: .male)
        return try XCTUnwrap(found)
    }

    func test刻度尺大成走到八成三下一階的刻度在五分之四() throws {
        let squat = try XCTUnwrap(Tables.moves.first { $0.key == .squat })
        let found = Digest.preview(move: squat, kg: 90, reps: 5, bodyweightKg: 72, sex: .male)
        let result = try XCTUnwrap(found)
        // 比值 1.4583：大成 1.25、圓滿 1.5，走了 (1.4583 − 1.25) ÷ 0.25 = 0.8333，分數 3.8333
        XCTAssertEqual(result.score, 3.8333333333333333, accuracy: 1e-9)
        XCTAssertEqual(result.scaleFraction, 0.7666666666666667, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(result.nextScaleFraction), 0.8, accuracy: 1e-9)
    }

    func test刻度尺到了化境停在最右邊沒有下一階() throws {
        let result = try preview(.squat, kg: 200, reps: 5)
        XCTAssertEqual(result.scaleFraction, 1, accuracy: 1e-9)
        XCTAssertNil(result.nextScaleFraction)
    }

    func test估計1RM比歷來最高還高才算破紀錄一樣高不算() throws {
        let result = try digest(body, fiveLifts())
        let squat = try XCTUnwrap(result.moveCards.first { $0.move.key == .squat })
        // 歷來最高是 105 公斤 5 下，估計 1RM 122.5
        XCTAssertEqual(try XCTUnwrap(squat.bestEstimatedOneRepMaxKg), 122.5, accuracy: 1e-9)
        XCTAssertFalse(squat.isRecord(try preview(.squat, kg: 105, reps: 5)))
        XCTAssertTrue(squat.isRecord(try preview(.squat, kg: 107.5, reps: 5)))
        XCTAssertTrue(squat.isRecord(try preview(.squat, kg: 105, reps: 6)))
    }

    func test這門還沒有紀錄或是居家功法都不算破紀錄() throws {
        let result = try digest(body, fiveLifts())
        let dead = try XCTUnwrap(result.moveCards.first { $0.move.key == .dead })
        XCTAssertNil(dead.bestEstimatedOneRepMaxKg)
        XCTAssertFalse(dead.isRecord(try preview(.dead, kg: 200, reps: 5)))
        let pushUp = try XCTUnwrap(result.moveCards.first { $0.move.key == .pushUp })
        XCTAssertNil(pushUp.bestEstimatedOneRepMaxKg)
        XCTAssertFalse(pushUp.isRecord(try preview(.pushUp, kg: 0, reps: 50)))
    }
}
