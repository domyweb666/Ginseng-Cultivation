import XCTest

@testable import RencanCore

// 女性版（片 B5）。網頁版沒有女性表，沒有標準答案可以對，所以測試把算式寫出來：
//   k =（22 − 14.6）÷（25 − 16.7）≈ 0.8916
//   男性等值 = 16.7 +（女性 FFMI − 14.6）÷ k，再拿去算體魄：（男性等值 − 17.5）× 300 無條件捨去
// 規則與出處在 .vibe/女性版規則.md 與 .vibe/修為制規則.md 第三節。測試用的女性身高一律 160。

private let scale = (22 - 14.6) / (25 - 16.7)
private let heightCm: Double = 160

private func weighing(_ kg: Double, bodyFat: Double) -> MeasurementEntry {
    MeasurementEntry(id: "a", date: "2026-03-01", weightKg: kg, bodyFatPercent: bodyFat)
}

/// 體魄：女性 FFMI 換成男性等值再算。
final class FemalePhysiqueTests: XCTestCase {
    func test女性身高160去脂46公斤的男性等值FFMI是21點89() {
        // FFMI = 46 ÷ 1.6² + 6.3 ×（1.8 − 1.6）= 19.22875
        let ffmi = Formulas.ffmi(leanMassKg: 46, heightCm: heightCm)
        XCTAssertEqual(ffmi, 46 / (1.6 * 1.6) + 6.3 * (1.8 - 1.6), accuracy: 1e-9)
        // 男性等值 = 16.7 +（19.22875 − 14.6）÷ k = 21.8917
        let equivalent = Sex.female.maleEquivalentFFMI(ffmi)
        XCTAssertEqual(equivalent, 16.7 + (ffmi - 14.6) / scale, accuracy: 1e-9)
        XCTAssertEqual(equivalent, 21.8917, accuracy: 1e-4)
        // 體魄 =（21.8917 − 17.5）× 300 = 1317.5，捨去是 1317
        XCTAssertEqual(Formulas.physiquePoints(ffmi: ffmi, sex: .female), 1317)
    }

    func test男性的FFMI不換算() {
        XCTAssertEqual(Sex.male.maleEquivalentFFMI(20.32), 20.32)
    }

    func test女性FFMI15的男性等值不到17點5體魄是0() {
        // 16.7 +（15 − 14.6）÷ k = 17.1486
        XCTAssertEqual(Sex.female.maleEquivalentFFMI(15), 17.1486, accuracy: 1e-4)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 15, sex: .female), 0)
    }

    func test同樣的FFMI女性的體魄比男性高() {
        // 女性 19：男性等值 16.7 + 4.4 ÷ k = 21.6351，體魄 1240；男性 19 是 450
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 19, sex: .female), 1240)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 19, sex: .male), 450)
    }
}

/// 體脂門檻與功法門檻。
final class FemaleRulesTests: XCTestCase {
    private func judge(_ new: MeasurementEntry, sex: Sex) throws -> MeasurementJudgement {
        try Judgement.measurementOutcome(
            new: new, before: [], lifts: [], heightCm: heightCm, sex: sex
        )
    }

    private func move(_ key: MoveKey) throws -> Move {
        try XCTUnwrap(Tables.moves.first { $0.key == key })
    }

    /// 女性門檻跟規則檔寫的一樣，而且等於男性門檻乘上係數。
    private func checkThresholds(_ key: MoveKey, _ expected: [Double], factor: Double) throws {
        let found = try move(key)
        XCTAssertEqual(found.thresholds(for: .female), expected)
        for (female, male) in zip(expected, found.thresholds(for: .male)) {
            XCTAssertEqual(female, male * factor, accuracy: 1e-9)
        }
    }

    // MARK: 根基不穩

    func test女性體脂26穩() throws {
        let result = try judge(weighing(55, bodyFat: 26), sex: .female)
        XCTAssertEqual(result.outcome, .enteredPath)
        // 去脂 40.7：FFMI 17.1584，男性等值 19.5696，體魄 620
        XCTAssertEqual(result.standing.label, "築基後期")
    }

    func test女性體脂28根基不穩() throws {
        let result = try judge(weighing(55, bodyFat: 28), sex: .female)
        XCTAssertEqual(result.outcome, .unstable)
        XCTAssertEqual(result.standing.label, "築基初期", "體脂超標那次不算進體魄，修為是 0")
    }

    func test女性體脂剛好27不算超過() throws {
        let result = try judge(weighing(55, bodyFat: 27), sex: .female)
        XCTAssertEqual(result.outcome, .enteredPath)
    }

    func test同樣體脂26男性是根基不穩() throws {
        let result = try judge(weighing(55, bodyFat: 26), sex: .male)
        XCTAssertEqual(result.outcome, .unstable)
    }

    func test女性顯示的FFMI是她真實的FFMI不換算() throws {
        // 55 公斤、體脂 26%：去脂 40.7，FFMI = 40.7 ÷ 1.6² + 6.3 × 0.2 = 17.1584
        let result = try judge(weighing(55, bodyFat: 26), sex: .female)
        XCTAssertEqual(result.ffmi, 40.7 / (1.6 * 1.6) + 6.3 * 0.2, accuracy: 1e-9)
    }

    func test體脂25女性算進體魄男性不算() throws {
        // 56 公斤 25%：去脂 42，FFMI 17.66625，男性等值 20.1392，體魄 791
        let measurements = [weighing(56, bodyFat: 25)]
        let female = try Formulas.cultivation(
            lifts: [], measurements: measurements, heightCm: heightCm, sex: .female
        )
        let male = try Formulas.cultivation(
            lifts: [], measurements: measurements, heightCm: heightCm, sex: .male
        )
        XCTAssertEqual(female.physiquePoints, 791)
        XCTAssertEqual(male.physiquePoints, 0)
    }

    // MARK: 六門功法

    func test女性坐馬樁深蹲的門檻是男性的七成() throws {
        try checkThresholds(.squat, [0.525, 0.7, 0.875, 1.05, 1.4], factor: 0.7)
    }

    func test女性拔山式硬舉的門檻是男性的七成() throws {
        try checkThresholds(.dead, [0.7, 0.875, 1.05, 1.4, 1.75], factor: 0.7)
    }

    func test女性推山掌臥推的門檻是男性的六成() throws {
        try checkThresholds(.bench, [0.3, 0.45, 0.6, 0.75, 0.9], factor: 0.6)
    }

    func test女性托天式肩推的門檻是男性的六成() throws {
        try checkThresholds(.ohp, [0.21, 0.3, 0.39, 0.48, 0.6], factor: 0.6)
    }

    func test女性挽弓式划船的門檻是男性的六成() throws {
        try checkThresholds(.row, [0.3, 0.45, 0.6, 0.75, 0.9], factor: 0.6)
    }

    // 2026-11-18 擴成十二門加的六門

    func test女性抱鼎樁前蹲的門檻是男性的七成() throws {
        try checkThresholds(.frontSquat, [0.385, 0.49, 0.63, 0.735, 1.015], factor: 0.7)
    }

    func test女性探海式羅馬尼亞硬舉的門檻是男性的七成() throws {
        try checkThresholds(.romanianDeadlift, [0.525, 0.665, 0.77, 1.05, 1.33], factor: 0.7)
    }

    func test女性架橋式臀推不打折跟男性一樣() throws {
        try checkThresholds(.hipThrust, [0.75, 1.0, 1.25, 1.5, 2.0], factor: 1)
    }

    func test女性推月掌上斜臥推的門檻是男性的六成() throws {
        try checkThresholds(.inclineBench, [0.24, 0.36, 0.48, 0.6, 0.72], factor: 0.6)
    }

    func test女性捧丹手彎舉的門檻是男性的六成() throws {
        try checkThresholds(.curl, [0.15, 0.21, 0.3, 0.36, 0.42], factor: 0.6)
    }

    func test女性撐柱式雙槓撐體的門檻另訂自重一下是入門() throws {
        let dip = try move(.dip)
        XCTAssertEqual(dip.thresholds(for: .female), [1.0, 1.1, 1.2, 1.33, 1.5])
        XCTAssertEqual(Formulas.moveLevel(move: dip, ratio: 1.0, sex: .female), 1)
        XCTAssertEqual(Formulas.moveLevel(move: dip, ratio: 1.0, sex: .male), 0)
    }

    func test女性攀雲梯引體向上的門檻另訂不照乘() throws {
        let pull = try move(.pull)
        XCTAssertEqual(pull.thresholds(for: .female), [1.0, 1.1, 1.2, 1.33, 1.5])
    }

    func test女性自重做一下引體向上是入門男性還沒入門() throws {
        let lift = LiftEntry(id: "p", date: "2026-03-02", move: .pull, kg: 0, reps: 1, sets: 1)
        let found = Formulas.liftCalc(lift, measurements: [weighing(55, bodyFat: 26)])
        let calc = try XCTUnwrap(found)
        // 徒手做一下：估計 1RM 就是體重，比值剛好 1.0
        XCTAssertEqual(calc.ratio, 1.0)
        XCTAssertEqual(Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: .female), 1)
        XCTAssertEqual(Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: .male), 0)
    }

    func test女性臥推到體重的0點6倍是大成男性只算入門() throws {
        let bench = try move(.bench)
        XCTAssertEqual(Formulas.moveLevel(move: bench, ratio: 0.6, sex: .female), 3)
        XCTAssertEqual(Formulas.moveLevel(move: bench, ratio: 0.6, sex: .male), 1)
    }

    func test男性的功法門檻沒被女性版動到() {
        for move in Tables.moves {
            XCTAssertEqual(move.thresholds(for: .male), move.thresholds)
        }
    }

    func test女性記修煉的功法突破用女性門檻() throws {
        // 體重 55：臥推 26 公斤 5 下比值 0.55（女性小成），29.5 公斤 5 下比值 0.63（女性大成）
        let before = LiftEntry(
            id: "a", date: "2026-03-02", move: .bench, kg: 26, reps: 5, sets: 3, bodyweightKg: 55
        )
        let new = LiftEntry(
            id: "b", date: "2026-03-09", move: .bench, kg: 29.5, reps: 5, sets: 3,
            bodyweightKg: 55
        )
        let female = try Judgement.liftOutcome(
            new: new, before: [before], measurements: [], heightCm: heightCm, sex: .female
        )
        let male = try Judgement.liftOutcome(
            new: new, before: [before], measurements: [], heightCm: heightCm, sex: .male
        )
        // 女性從小成到大成，修為 150 + 10 變 300 + 20，跨到築基後期，所以結果是境界突破
        XCTAssertEqual(female.outcome, .breakthrough)
        XCTAssertTrue(female.isLevelUp)
        XCTAssertEqual(female.level, 3)
        XCTAssertEqual(male.outcome, .personalBest)
        XCTAssertEqual(male.level, 1)
    }
}
