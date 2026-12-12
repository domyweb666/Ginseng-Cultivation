import XCTest

@testable import RencanCore

// 女性版（片 B5）。網頁版沒有女性表，沒有標準答案可以對，所以測試把算式寫出來。
// 體魄 2026-12-10 改第三代：女性查自己的參考表（Tables.femalePhysiqueReference），不換算成男性等值：
//   share = 兩點之間直線內插，體魄 = 1000 ×（−ln(1 − share)）無條件捨去。
// 規則與出處在 .vibe/女性版規則.md 與 .vibe/修為制規則.md 第三節。測試用的女性身高一律 160。

private let heightCm: Double = 160

private func weighing(_ kg: Double, bodyFat: Double) -> MeasurementEntry {
    MeasurementEntry(id: "a", date: "2026-03-01", weightKg: kg, bodyFatPercent: bodyFat)
}

/// 體魄：女性查女性參考表。
final class FemalePhysiqueTests: XCTestCase {
    func test女性身高160去脂46公斤贏過九成多的女生() {
        // FFMI = 46 ÷ 1.6² + 6.3 ×（1.8 − 1.6）= 19.22875
        let ffmi = Formulas.ffmi(leanMassKg: 46, heightCm: heightCm)
        XCTAssertEqual(ffmi, 46 / (1.6 * 1.6) + 6.3 * (1.8 - 1.6), accuracy: 1e-9)
        // 在 18.7（0.90）與 19.6（0.965）之間：0.90 + 0.065 ×（0.52875 ÷ 0.9）= 0.93819
        let share = Formulas.physiqueShare(ffmi: ffmi, sex: .female)
        XCTAssertEqual(share, 0.90 + 0.065 * (ffmi - 18.7) / 0.9, accuracy: 1e-9)
        // 體魄 = 1000 ×（−ln(0.06181)）= 2783.6，捨去是 2783
        XCTAssertEqual(Formulas.physiquePoints(ffmi: ffmi, sex: .female), 2783)
    }

    func test男女查的是各自的表() {
        XCTAssertEqual(Sex.male.physiqueReference, Tables.malePhysiqueReference)
        XCTAssertEqual(Sex.female.physiqueReference, Tables.femalePhysiqueReference)
    }

    func test天梯女性的FFMI參考切點跟男性贏過一樣多的人() {
        // 女性的切點是照兩張參考表換算、進到小數一位，所以 share 只差一點點。
        let male = Sex.male.realmReferenceFFMI
        let female = Sex.female.realmReferenceFFMI
        XCTAssertEqual(male.count, Tables.realms.count - 1)
        XCTAssertEqual(female.count, male.count)
        for (maleBound, femaleBound) in zip(male, female) {
            let maleShare = Formulas.physiqueShare(ffmi: maleBound, sex: .male)
            let femaleShare = Formulas.physiqueShare(ffmi: femaleBound, sex: .female)
            let message = "切點 \(maleBound) 對 \(femaleBound)"
            XCTAssertEqual(femaleShare, maleShare, accuracy: 0.02, message)
        }
    }

    func test女性FFMI15贏過不到一成() {
        // 在 14.5（0.04）與 15.5（0.15）中間：0.095，體魄 99
        XCTAssertEqual(Formulas.physiqueShare(ffmi: 15, sex: .female), 0.095, accuracy: 1e-9)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 15, sex: .female), 99)
    }

    func test同樣的FFMI女性的體魄比男性高() {
        // 女性 19：share 0.92167，體魄 2546；男性 19 是 0.13，139
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 19, sex: .female), 2546)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 19, sex: .male), 139)
    }

    func test兩張表的FFMI和比例都一路遞增() {
        for table in [Tables.malePhysiqueReference, Tables.femalePhysiqueReference] {
            XCTAssertEqual(table.first?.share, 0)
            for (lower, higher) in zip(table, table.dropFirst()) {
                XCTAssertLessThan(lower.ffmi, higher.ffmi)
                XCTAssertLessThan(lower.share, higher.share)
            }
        }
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
        // 去脂 40.7：FFMI 17.1584，女性表 share 0.5916，體魄 895
        XCTAssertEqual(result.standing.label, "金丹初期")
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
        // 56 公斤 25%：去脂 42，FFMI 17.66625，女性表 share 0.7249，體魄 1290
        let measurements = [weighing(56, bodyFat: 25)]
        let female = try Formulas.cultivation(
            lifts: [], measurements: measurements, heightCm: heightCm, sex: .female
        )
        let male = try Formulas.cultivation(
            lifts: [], measurements: measurements, heightCm: heightCm, sex: .male
        )
        XCTAssertEqual(female.physiquePoints, 1290)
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
