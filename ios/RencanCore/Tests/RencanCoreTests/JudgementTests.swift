import XCTest

@testable import RencanCore

// 慶祝判定的每一條路。測試名的「第幾列」對著 .vibe/修為制規則.md 第六節的兩張表。
// 身高一律 174 的男性。答案照規則手算：
//   體魄 2026-12-10 改第三代（查參考表換排名），量測直接給去脂體重，讓體魄落在想測的位置：
//   體重 70、體脂 18%、去脂 61.6：FFMI 20.7241，體魄 695，築基後期（金丹從 800 起）。
//   體重 70.4、體脂 14.2%、去脂 63.3：FFMI 21.2856，體魄 994，金丹初期。
//   去脂 70：FFMI 23.4986，體魄 2812，元嬰初期。
//   體重 70 時深蹲 5 下：40 公斤未入門 0、55 公斤入門 50、60 公斤小成 150、80 公斤大成 300。
//   所以量過 70／18% 的人連練 n 天 60 公斤深蹲，修為是 695 + 150 + 10n，第一天就到金丹初期（800）。

private let heightCm: Double = 174
/// 體魄 695（築基後期）、994（金丹初期）、2812（元嬰初期）的去脂體重。
private let foundationLateLean = 61.6
private let coreEarlyLean = 63.3
private let nascentLean: Double = 70

private func weighing(
    _ kg: Double, bodyFat: Double, on date: String, lean: Double? = nil
) -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: kg, bodyFatPercent: bodyFat, leanMassKg: lean)
}

private func lift(
    _ move: MoveKey, kg: Double, on date: String, bodyweightKg: Double? = nil
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue, date: date, move: move, kg: kg, reps: 5, sets: 3,
        bodyweightKg: bodyweightKg
    )
}

/// 一月份連續幾天，每天深蹲 5 下，預設 60 公斤（體重 70 時是小成）。
private func squatDays(
    _ count: Int, kg: Double = 60, bodyweightKg: Double? = nil
) -> [LiftEntry] {
    (1...count).map { day in
        let date = day < 10 ? "2026-01-0\(day)" : "2026-01-\(day)"
        return lift(.squat, kg: kg, on: date, bodyweightKg: bodyweightKg)
    }
}

/// 第一張表原本就有的幾列：宗門晉升、功法突破、功法精進、開練、修煉 +1。
/// 引氣入體、出關、沒量過體重的精進在 ReturnTests。新的那筆都在最後一筆之後 21 天以內。
final class LiftJudgementTests: XCTestCase {
    private let body = [weighing(70, bodyFat: 18, on: "2025-12-01", lean: foundationLateLean)]

    private func judge(_ new: LiftEntry, before: [LiftEntry]) throws -> LiftJudgement {
        try Judgement.liftOutcome(
            new: new, before: before, measurements: body, heightCm: heightCm
        )
    }

    func test第2列這筆讓修煉天數到8天升外門是宗門晉升() throws {
        let result = try judge(lift(.squat, kg: 60, on: "2026-01-20"), before: squatDays(7))
        XCTAssertEqual(result.outcome, .sectPromotion)
        XCTAssertEqual(result.trainDaysAfter, 8)
        XCTAssertEqual(result.sectAfter.title, "外門弟子")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test同一天記第二筆不重複算天所以不晉升() throws {
        let result = try judge(lift(.bench, kg: 40, on: "2026-01-07"), before: squatDays(7))
        XCTAssertEqual(result.outcome, .firstRecord)
        XCTAssertEqual(result.trainDaysAfter, 7)
        XCTAssertEqual(result.sectAfter.title, "雜役弟子")
    }

    func test宗門晉升排在功法突破前面() throws {
        let result = try judge(lift(.squat, kg: 80, on: "2026-01-20"), before: squatDays(7))
        XCTAssertEqual(result.outcome, .sectPromotion)
        XCTAssertTrue(result.isLevelUp)
    }

    func test第8列這門功法以前一筆都沒有是開練() throws {
        let result = try judge(lift(.bench, kg: 40, on: "2026-01-20"), before: squatDays(3))
        XCTAssertEqual(result.outcome, .firstRecord)
        XCTAssertEqual(result.level, 1)
    }

    func test第5列比值跨過下一階門檻是功法突破() throws {
        // 修為 695 + 300 + 40 = 1035，還在金丹初期，所以不是境界突破
        let result = try judge(lift(.squat, kg: 80, on: "2026-01-20"), before: squatDays(3))
        XCTAssertEqual(result.outcome, .levelUp)
        XCTAssertEqual(result.level, 3)
        XCTAssertTrue(result.isLevelUp)
        XCTAssertEqual(result.standing.label, "金丹初期")
    }

    func test第6列估計1RM比歷來最高還高是功法精進() throws {
        let result = try judge(lift(.squat, kg: 62.5, on: "2026-01-20"), before: squatDays(3))
        XCTAssertEqual(result.outcome, .personalBest)
        XCTAssertEqual(try XCTUnwrap(result.gainKg), 2.9166666666666714, accuracy: 1e-6)
        XCTAssertFalse(result.isLevelUp)
    }

    func test第9列以上都不是就是修煉加1() throws {
        let result = try judge(lift(.squat, kg: 55, on: "2026-01-20"), before: squatDays(3))
        XCTAssertEqual(result.outcome, .logged)
        XCTAssertNil(result.gainKg)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test體重掉了比值變高但1RM沒變不放精進() throws {
        let before = [lift(.squat, kg: 60, on: "2026-01-05", bodyweightKg: 72)]
        let new = lift(.squat, kg: 60, on: "2026-01-20", bodyweightKg: 70.5)
        let result = try judge(new, before: before)
        XCTAssertEqual(result.outcome, .logged)
        XCTAssertNil(result.gainKg)
    }

    func test引體向上體重變重做一樣多下也算功法精進() throws {
        let before = [lift(.pull, kg: 0, on: "2026-01-05", bodyweightKg: 70)]
        let new = lift(.pull, kg: 0, on: "2026-01-20", bodyweightKg: 72)
        let result = try judge(new, before: before)
        XCTAssertEqual(result.outcome, .personalBest)
        XCTAssertEqual(try XCTUnwrap(result.gainKg), 2.3333333333333286, accuracy: 1e-6)
    }

    func test從沒量過體重跨過門檻的重量不算突破只算精進() throws {
        // 80 ×（1 + 5 ÷ 30）= 93.3333，比 70 多 23.3333；沒體重算不出比值，不會有功法突破
        let result = try Judgement.liftOutcome(
            new: lift(.squat, kg: 80, on: "2026-01-20"), before: squatDays(3), measurements: [],
            heightCm: heightCm
        )
        XCTAssertEqual(result.outcome, .personalBest)
        XCTAssertEqual(try XCTUnwrap(result.gainKg), 23.3333333, accuracy: 1e-6)
        XCTAssertNil(result.calc)
        XCTAssertNil(result.level)
    }

    func test從沒量過體重但天數到了照樣宗門晉升() throws {
        let result = try Judgement.liftOutcome(
            new: lift(.squat, kg: 60, on: "2026-01-20"), before: squatDays(7), measurements: [],
            heightCm: heightCm
        )
        XCTAssertEqual(result.outcome, .sectPromotion)
        XCTAssertEqual(result.sectAfter.title, "外門弟子")
    }
}

/// 第一張表修為制多的兩列：大境界突破、境界突破，還有它們跟別列的先後、補登。
final class LiftRealmJudgementTests: XCTestCase {
    private let body = [weighing(70, bodyFat: 18, on: "2025-12-01", lean: foundationLateLean)]

    private func judge(
        _ new: LiftEntry, before: [LiftEntry], measurements: [MeasurementEntry] = []
    ) throws -> LiftJudgement {
        try Judgement.liftOutcome(
            new: new, before: before, measurements: measurements, heightCm: heightCm
        )
    }

    func test第4列只記修煉第6天到築基中期是境界突破() throws {
        // 沒量過：修為只有道行，5 天 50，第 6 天 60 到築基中期
        let result = try judge(lift(.squat, kg: 60, on: "2026-01-20"), before: squatDays(5))
        XCTAssertEqual(result.outcome, .breakthrough)
        XCTAssertEqual(result.standing.label, "築基中期")
        // 上一次突破是 1 月 1 日入道那天
        XCTAssertEqual(result.daysSincePrevious, 19)
    }

    func test第1列跨進金丹是大境界突破() throws {
        // 存之前 695 + 50 + 10 = 755（築基後期）；這筆小成：695 + 150 + 20 = 865（金丹初期）
        let before = [lift(.squat, kg: 55, on: "2026-01-05")]
        let new = lift(.squat, kg: 60, on: "2026-01-20")
        let result = try judge(new, before: before, measurements: body)
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertTrue(result.isLevelUp)
        // 上一次突破是 2025-12-01 量測那天
        XCTAssertEqual(result.daysSincePrevious, 50)
    }

    func test體重掉了讓比值跨過門檻連帶跨進金丹() throws {
        // 體重 72 時 60 公斤是入門：695 + 50 + 10 = 755；體重 69 時是小成：695 + 150 + 20 = 865
        let before = [lift(.squat, kg: 60, on: "2026-01-05", bodyweightKg: 72)]
        let new = lift(.squat, kg: 60, on: "2026-01-20", bodyweightKg: 69)
        let result = try judge(new, before: before, measurements: body)
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.level, 2)
        XCTAssertTrue(result.isLevelUp)
    }

    func test大境界突破排在宗門晉升前面() throws {
        // 7 天 40 公斤（未入門）：695 + 70 = 765；第 8 天小成：695 + 150 + 80 = 925，同時升外門
        let new = lift(.squat, kg: 60, on: "2026-01-20")
        let result = try judge(new, before: squatDays(7, kg: 40), measurements: body)
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.sectAfter.title, "外門弟子")
    }

    func test大境界突破排在引氣入體前面() throws {
        // 量過才記第一筆：695 + 150 + 10 = 855，從築基後期到金丹初期
        let new = lift(.squat, kg: 60, on: "2026-01-03")
        let result = try judge(new, before: [], measurements: body)
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.daysSincePrevious, 33)
    }

    func test宗門晉升排在境界突破前面() throws {
        // 7 天未入門是 70（築基中期）；第 8 天大成：300 + 80 = 380（築基後期），同時升外門
        let new = lift(.squat, kg: 80, on: "2026-01-20", bodyweightKg: 70)
        let result = try judge(new, before: squatDays(7, kg: 40, bodyweightKg: 70))
        XCTAssertEqual(result.outcome, .sectPromotion)
        XCTAssertEqual(result.standing.label, "築基後期")
        XCTAssertNil(result.daysSincePrevious, "結果不是境界突破就不帶天數")
    }

    func test引氣入體排在境界突破前面() throws {
        // 只量過一次體脂超標的（修為 0）。第一筆用那次的體重 80 算是入門：50 + 10 = 60，築基中期
        let heavy = [weighing(80, bodyFat: 24, on: "2025-12-01")]
        let new = lift(.squat, kg: 60, on: "2026-01-03")
        let result = try judge(new, before: [], measurements: heavy)
        XCTAssertEqual(result.outcome, .firstLift)
        XCTAssertEqual(result.standing.label, "築基中期")
    }

    func test境界突破排在功法突破前面() throws {
        // 入門那天 50 + 10 = 60（築基中期）；隔天大成：300 + 20 = 320（築基後期）
        let before = [lift(.squat, kg: 50, on: "2026-01-01", bodyweightKg: 70)]
        let new = lift(.squat, kg: 80, on: "2026-01-02", bodyweightKg: 70)
        let result = try judge(new, before: before)
        XCTAssertEqual(result.outcome, .breakthrough)
        XCTAssertTrue(result.isLevelUp)
        XCTAssertEqual(result.daysSincePrevious, 1)
    }

    func test一筆紀錄都沒有時再強也是引氣入體不算境界突破() throws {
        // 化境 750 + 10 = 760，一筆就到築基後期；但存之前沒有境界
        let new = lift(.squat, kg: 125, on: "2026-01-03", bodyweightKg: 70)
        let result = try judge(new, before: [])
        XCTAssertEqual(result.outcome, .firstLift)
        XCTAssertEqual(result.standing.label, "築基後期")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test補登比上次突破早的日期不放境界突破() throws {
        // 1 月頭 5 天是 50；補登去年 12 月一筆，修為 60 到築基中期，但日期比入道那天早
        let backfill = lift(.squat, kg: 60, on: "2025-12-20")
        let result = try judge(backfill, before: squatDays(5))
        XCTAssertEqual(result.outcome, .logged)
        XCTAssertEqual(result.standing.label, "築基中期")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test跟上次突破同一天再記一筆不算補登() throws {
        // 未入門那筆是 10；同一天臥推入門：50 + 10 = 60，築基中期
        let before = [lift(.squat, kg: 40, on: "2026-01-01", bodyweightKg: 70)]
        let new = lift(.bench, kg: 40, on: "2026-01-01", bodyweightKg: 70)
        let result = try judge(new, before: before)
        XCTAssertEqual(result.outcome, .breakthrough)
        XCTAssertEqual(result.daysSincePrevious, 0)
    }
}

/// 第二張表：量一次體組成，由上往下四選一。
final class MeasurementJudgementTests: XCTestCase {
    /// 體魄 695，築基後期
    private let foundationLate = weighing(
        70, bodyFat: 18, on: "2026-02-05", lean: foundationLateLean
    )
    /// 體魄 994，金丹初期
    private let coreEarly = weighing(70.4, bodyFat: 14.2, on: "2026-02-05", lean: coreEarlyLean)
    /// 去脂 70：FFMI 23.50，體魄 2812，元嬰初期
    private func nascent(on date: String) -> MeasurementEntry {
        weighing(90, bodyFat: 11, on: date, lean: nascentLean)
    }

    private func judge(
        _ new: MeasurementEntry, before: [MeasurementEntry], lifts: [LiftEntry] = []
    ) throws -> MeasurementJudgement {
        try Judgement.measurementOutcome(
            new: new, before: before, lifts: lifts, heightCm: heightCm
        )
    }

    func test第1列體脂超過20是根基不穩不算進體魄() throws {
        let result = try judge(weighing(80, bodyFat: 24, on: "2026-03-05"), before: [])
        XCTAssertEqual(result.outcome, .unstable)
        XCTAssertEqual(result.standing.label, "築基初期")
        XCTAssertEqual(result.ffmi, 20.4599, accuracy: 1e-4)
    }

    func test根基不穩不帶宗門晉升那一句() throws {
        let new = weighing(80, bodyFat: 24, on: "2026-03-05")
        let result = try judge(new, before: [], lifts: squatDays(28))
        XCTAssertEqual(result.outcome, .unstable)
        XCTAssertNil(result.promotedSectTitle)
    }

    func test體脂剛好20不算超過() throws {
        let result = try judge(weighing(70, bodyFat: 20, on: "2026-03-05"), before: [])
        XCTAssertEqual(result.outcome, .enteredPath)
    }

    func test第2列一筆紀錄都沒有時量第一次是踏入仙途() throws {
        let result = try judge(foundationLate, before: [])
        XCTAssertEqual(result.outcome, .enteredPath)
        XCTAssertEqual(result.standing.label, "築基後期")
        XCTAssertNil(result.daysSincePrevious)
        XCTAssertNil(result.promotedSectTitle)
    }

    func test踏入仙途就到元嬰會帶客卿那一句() throws {
        let result = try judge(nascent(on: "2026-02-05"), before: [])
        XCTAssertEqual(result.outcome, .enteredPath)
        XCTAssertEqual(result.standing.label, "元嬰初期")
        XCTAssertEqual(result.promotedSectTitle, "客卿")
    }

    func test以前量過體脂超標的就不再是踏入仙途() throws {
        // 存之前修為 0（築基初期）；這次 695 到築基後期，同一個大境界
        let heavy = weighing(80, bodyFat: 24, on: "2026-02-01")
        let result = try judge(foundationLate, before: [heavy])
        XCTAssertEqual(result.outcome, .breakthrough)
        XCTAssertEqual(result.daysSincePrevious, 4)
    }

    func test練過才第一次量不是踏入仙途() throws {
        // 存之前只有道行 30；量了有體重，功法 150、體魄 695：875，金丹初期
        let new = weighing(70, bodyFat: 18, on: "2026-01-10", lean: foundationLateLean)
        let result = try judge(new, before: [], lifts: squatDays(3))
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertEqual(result.daysSincePrevious, 9)
    }

    func test第3列跨到新的大境界是大境界突破而且帶宗門那一句() throws {
        // 隔 120 天，只有這次自己算平均：體魄 2812，元嬰初期；修煉 0 天所以是客卿
        let result = try judge(nascent(on: "2026-06-05"), before: [foundationLate])
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.standing.label, "元嬰初期")
        XCTAssertEqual(result.daysSincePrevious, 120)
        XCTAssertEqual(result.promotedSectTitle, "客卿")
    }

    func test跟上次突破同一天再量到更高也算突破() throws {
        let result = try judge(coreEarly, before: [foundationLate])
        XCTAssertEqual(result.outcome, .majorBreakthrough)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertEqual(result.daysSincePrevious, 0)
    }

    func test第4列量到比較低是結算境界不降() throws {
        let new = weighing(70, bodyFat: 18, on: "2026-03-05", lean: foundationLateLean)
        let result = try judge(new, before: [coreEarly])
        XCTAssertEqual(result.outcome, .settled)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test補登過去日期的量測不放煙火() throws {
        let backfill = weighing(70.4, bodyFat: 14.2, on: "2026-01-10", lean: coreEarlyLean)
        let result = try judge(backfill, before: [foundationLate])
        XCTAssertEqual(result.outcome, .settled)
        XCTAssertEqual(result.standing.label, "金丹初期")
        XCTAssertNil(result.daysSincePrevious)
    }

    func test結算不帶宗門晉升那一句() throws {
        // 補登一筆元嬰的量測：修煉 28 天本來會變客卿，但補登是結算，不帶那一句
        let result = try judge(
            nascent(on: "2026-01-01"), before: [foundationLate], lifts: squatDays(28)
        )
        XCTAssertEqual(result.outcome, .settled)
        XCTAssertEqual(result.standing.label, "元嬰初期")
        XCTAssertNil(result.promotedSectTitle)
    }
}
