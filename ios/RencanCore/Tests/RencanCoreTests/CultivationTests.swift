import XCTest

@testable import RencanCore

// 修為制（.vibe/修為制規則.md）。網頁版還是舊規則，沒有答案可以對，所以答案都照規則手算：
//   道行 = 修煉天數 × 10；功法 = 每門最高等級的 0、50、150、300、500、750 加起來；
//   體魄（第三代）：FFMI 查同性別參考表、兩點之間直線內插得到贏過幾成（share，最多 0.998），
//   1000 ×（−ln(1 − share)）無條件捨去。FFMI = 去脂 ÷ 身高² + 6.3 ×（1.8 − 身高）。
// 身高 174 的男性：身高² 是 3.0276，校正項 0.378。
//   體重 70、體脂 18%：去脂 57.4，FFMI 19.3369，share 0.1940，體魄 215。
//   體重 70.4、體脂 14.2%：去脂 60.4032，FFMI 20.3289，share 0.4022，體魄 514。
//   突破紀錄的測試直接給去脂 61.6（體重 70、體脂 18%）：FFMI 20.7241，體魄 695，築基後期。
// 體重 70 時深蹲 5 下（估計 1RM 是重量 × 7 ÷ 6）：
//   40 公斤未入門、50 入門、60 小成、80 大成、100 圓滿、125 化境。

/// 體魄 695（築基後期，金丹從 800 起）的去脂體重。
private let foundationLateLean = 61.6

private func weighing(
    _ kg: Double, bodyFat: Double, on date: String, lean: Double? = nil
) -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: kg, bodyFatPercent: bodyFat, leanMassKg: lean)
}

private func lift(
    _ move: MoveKey, kg: Double, on date: String, bodyweightKg: Double? = 70
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(kg), date: date, move: move, kg: kg, reps: 5, sets: 3,
        bodyweightKg: bodyweightKg
    )
}

private func cultivation(
    _ lifts: [LiftEntry], _ measurements: [MeasurementEntry] = [], heightCm: Double? = 174,
    sex: Sex? = .male
) throws -> Cultivation {
    try Formulas.cultivation(
        lifts: lifts, measurements: measurements, heightCm: heightCm, sex: sex
    )
}

/// 修為的三份各怎麼算。
final class CultivationPointsTests: XCTestCase {
    // MARK: 道行

    func test同一天記幾筆都只算一天一天10點() throws {
        let first = lift(.squat, kg: 60, on: "2026-01-01", bodyweightKg: nil)
        let second = lift(.bench, kg: 40, on: "2026-01-01", bodyweightKg: nil)
        let third = lift(.squat, kg: 60, on: "2026-01-03", bodyweightKg: nil)
        let result = try cultivation([first, second, third])
        XCTAssertEqual(result, Cultivation(dayPoints: 20, movePoints: 0, physiquePoints: 0))
        XCTAssertEqual(result.total, 20)
    }

    func test一筆紀錄都沒有三份都是0() throws {
        XCTAssertEqual(try cultivation([]).total, 0)
    }

    // MARK: 功法

    func test功法六個等級各值幾點() throws {
        let loads: [Double] = [40, 50, 60, 80, 100, 125]
        let expected = [0, 50, 150, 300, 500, 750]
        for (kg, points) in zip(loads, expected) {
            let result = try cultivation([lift(.squat, kg: kg, on: "2026-01-01")])
            XCTAssertEqual(result.movePoints, points, "深蹲 \(kg) 公斤")
            XCTAssertEqual(result.dayPoints, 10)
        }
    }

    func test每門功法看歷來最高的那筆再加起來() throws {
        // 深蹲小成後來大成只算大成 300；臥推 40 公斤是 0.67 倍體重，入門 50
        let small = lift(.squat, kg: 60, on: "2026-01-01")
        let great = lift(.squat, kg: 80, on: "2026-01-02")
        let lighter = lift(.squat, kg: 50, on: "2026-01-03")
        let bench = lift(.bench, kg: 40, on: "2026-01-03")
        XCTAssertEqual(try cultivation([small, great, lighter, bench]).movePoints, 350)
    }

    func test沒有體重可算的那筆不計功法() throws {
        let unweighed = lift(.squat, kg: 80, on: "2026-01-01", bodyweightKg: nil)
        XCTAssertEqual(try cultivation([unweighed]).movePoints, 0)
        // 量過之後就找得到體重：80 公斤是 1.33 倍，大成
        let body = [weighing(70, bodyFat: 24, on: "2026-01-05")]
        XCTAssertEqual(try cultivation([unweighed], body).movePoints, 300)
    }

    func test沒選性別沒有功法和體魄只有道行() throws {
        let body = [weighing(70, bodyFat: 18, on: "2026-01-01")]
        let result = try cultivation([lift(.squat, kg: 80, on: "2026-01-02")], body, sex: nil)
        XCTAssertEqual(result, Cultivation(dayPoints: 10, movePoints: 0, physiquePoints: 0))
    }

    func test沒填身高沒有體魄功法照算() throws {
        let body = [weighing(70, bodyFat: 18, on: "2026-01-01")]
        let lifts = [lift(.squat, kg: 80, on: "2026-01-02")]
        let result = try cultivation(lifts, body, heightCm: nil)
        XCTAssertEqual(result, Cultivation(dayPoints: 10, movePoints: 300, physiquePoints: 0))
    }

    // MARK: 體魄

    func test體重70體脂18的體魄是215() throws {
        let result = try cultivation([], [weighing(70, bodyFat: 18, on: "2026-01-01")])
        XCTAssertEqual(result, Cultivation(dayPoints: 0, movePoints: 0, physiquePoints: 215))
    }

    func test男性FFMI不到17體魄是0() throws {
        // 去脂 50：FFMI 16.89
        let thin = weighing(60, bodyFat: 15, on: "2026-01-01", lean: 50)
        XCTAssertEqual(try cultivation([], [thin]).physiquePoints, 0)
    }

    func test體脂超標的量測不算進體魄() throws {
        // 體重 80、體脂 24%：FFMI 20.46，要是算的話有 570
        let heavy = weighing(80, bodyFat: 24, on: "2026-01-01")
        XCTAssertEqual(try cultivation([], [heavy]).physiquePoints, 0)
    }

    func test女性查女性的參考表() throws {
        // 身高 160、去脂 46：FFMI 19.22875，女性表 share 0.9382，體魄 2783
        let measurement = weighing(60, bodyFat: 19, on: "2026-01-01", lean: 46)
        let female = try cultivation([], [measurement], heightCm: 160, sex: .female)
        XCTAssertEqual(female.physiquePoints, 2783)
        // 同一筆當男性查男性表：share 0.1735，體魄 190
        let male = try cultivation([], [measurement], heightCm: 160, sex: .male)
        XCTAssertEqual(male.physiquePoints, 190)
    }

    func test體魄取歷來最高量到比較低不會掉() throws {
        // 隔 151 天，後面那次自己算平均只有 215；最高的還是 514
        let high = weighing(70.4, bodyFat: 14.2, on: "2026-01-05")
        let low = weighing(70, bodyFat: 18, on: "2026-06-05")
        XCTAssertEqual(try cultivation([], [low, high]).physiquePoints, 514)
    }

    func test體魄看三次平均不看單次() throws {
        // 去脂 58.22 與 60.4032 平均 59.3116：FFMI 19.9683，體魄 376；單看第二次會是 514
        let first = weighing(71, bodyFat: 18, on: "2026-02-05")
        let spike = weighing(70.4, bodyFat: 14.2, on: "2026-03-05")
        XCTAssertEqual(try cultivation([], [first, spike]).physiquePoints, 376)
    }

    func test一個FFMI換幾點體魄照參考表無條件捨去() {
        // 男性表：17 以下 0；19 是 0.13 → 139；20 是 0.32 → 385；21 是 0.57 → 843
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 17, sex: .male), 0)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 19, sex: .male), 139)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 20, sex: .male), 385)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 21, sex: .male), 843)
        // 兩點之間直線內插：18.5 在 0.04 與 0.13 中間，0.085 → 88
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 18.5, sex: .male), 88)
        // 女性 16：在 15.5（0.15）與 16.3（0.33）之間，0.2625 → 304；同樣的數字男性是 0
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 16, sex: .female), 304)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 16, sex: .male), 0)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 13.5, sex: .female), 0)
    }

    func test排名夾在99點8所以體魄最多6214() {
        // 男性 25 是 0.995 → 5298；26 以上照 0.9995 但夾到 0.998 → 6214
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 25, sex: .male), 5298)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 30, sex: .male), 6214)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 25, sex: .female), 6214)
    }

    func test離譜的FFMI不會讓體魄當掉() {
        XCTAssertEqual(Formulas.physiquePoints(ffmi: 1e300, sex: .male), 6214)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: .infinity, sex: .male), 0)
        XCTAssertEqual(Formulas.physiquePoints(ffmi: .nan, sex: .male), 0)
    }
}

/// 修為對到哪一期、還差多少、進度條。
final class CultivationStageTests: XCTestCase {
    func test每個門檻少1點還在前一期剛好和多1點都在這一期() {
        for (rank, threshold) in Tables.stageThresholds.enumerated() {
            XCTAssertEqual(Formulas.realmOf(points: threshold).stageRank, rank)
            XCTAssertEqual(Formulas.realmOf(points: threshold + 1).stageRank, rank)
            XCTAssertEqual(Formulas.realmOf(points: threshold - 1).stageRank, max(0, rank - 1))
        }
    }

    func test幾個修為各是哪一期() {
        let lowPoints = [0, 59, 60, 299, 300, 799, 800, 1700]
        let lowLabels = ["築基初期", "築基初期", "築基中期", "築基中期", "築基後期", "築基後期", "金丹初期", "金丹後期"]
        let highPoints = [2300, 6300, 11_000, 15_500, 20_999, 21_000]
        let highLabels = ["元嬰初期", "化神初期", "渡劫初期", "飛升初期", "飛升中期", "飛升後期"]
        XCTAssertEqual(lowPoints.count, lowLabels.count)
        for (points, label) in zip(lowPoints + highPoints, lowLabels + highLabels) {
            XCTAssertEqual(Formulas.realmOf(points: points).label, label, "修為 \(points)")
        }
    }

    func test境界帶著這一期的起點和下一期的門檻() {
        let standing = Formulas.realmOf(points: 1000)
        XCTAssertEqual(standing.realmIndex, 1)
        XCTAssertEqual(standing.stageIndex, 0)
        XCTAssertEqual(standing.stageRank, 3)
        XCTAssertEqual(standing.fromPoints, 800)
        XCTAssertEqual(standing.nextPoints, 1200)
        XCTAssertEqual(standing.realm.name, "金丹")
    }

    func test飛升後期沒有下一期再多也還是飛升後期() {
        let top = Formulas.realmOf(points: 21_000)
        XCTAssertNil(top.nextPoints)
        XCTAssertEqual(top.fromPoints, 21_000)
        XCTAssertEqual(Formulas.realmOf(points: 999_999).label, "飛升後期")
        XCTAssertNil(Formulas.nextStageGap(points: 21_000))
    }

    func test負的修為當成築基初期() {
        XCTAssertEqual(Formulas.realmOf(points: -5).label, "築基初期")
    }

    func test距下一期還差多少修為() {
        XCTAssertEqual(
            Formulas.nextStageGap(points: 1000), StageGap(nextLabel: "金丹中期", pointsNeeded: 200)
        )
        XCTAssertEqual(
            Formulas.nextStageGap(points: 799), StageGap(nextLabel: "金丹初期", pointsNeeded: 1)
        )
        XCTAssertEqual(
            Formulas.nextStageGap(points: 20_999), StageGap(nextLabel: "飛升後期", pointsNeeded: 1)
        )
    }

    func test這一期走了百分之幾最少2最多100() {
        let standing = Formulas.realmOf(points: 1000)
        // 金丹初期從 800 到 1200：1000 走了 200 ÷ 400 = 50%
        let percent = Formulas.stageProgressPercent(points: 1000, standing: standing)
        XCTAssertEqual(percent, 50, accuracy: 1e-9)
        XCTAssertEqual(Formulas.stageProgressPercent(points: 800, standing: standing), 2)
        XCTAssertEqual(Formulas.stageProgressPercent(points: 500, standing: standing), 2)
        XCTAssertEqual(Formulas.stageProgressPercent(points: 5000, standing: standing), 100)
    }

    func test飛升後期的進度條是滿的() {
        let top = Formulas.realmOf(points: 21_000)
        XCTAssertEqual(Formulas.stageProgressPercent(points: 21_000, standing: top), 100)
    }
}

/// 突破紀錄：有紀錄的日子由早到晚走一遍。
final class CultivationHistoryTests: XCTestCase {
    private func records(
        _ lifts: [LiftEntry], _ measurements: [MeasurementEntry] = []
    ) throws -> [Breakthrough] {
        try Formulas.breakthroughs(
            lifts: lifts, measurements: measurements, heightCm: 174, sex: .male
        )
    }

    /// 一月份連續幾天，每天深蹲 60 公斤，不帶體重。
    private func squatDays(_ count: Int) -> [LiftEntry] {
        (1...count).map { lift(.squat, kg: 60, on: "2026-01-0\($0)", bodyweightKg: nil) }
    }

    func test沒有任何紀錄突破紀錄是空的最高境界是沒有() throws {
        XCTAssertEqual(try records([]), [])
        let top = try Formulas.realmMax(lifts: [], measurements: [], heightCm: 174, sex: .male)
        XCTAssertEqual(top, Tables.noRealmIndex)
    }

    func test只有修煉沒有量測也有境界第一筆是入道起點() throws {
        // 第 1 天修為 10 是築基初期，第 6 天 60 到築基中期
        let all = try records(squatDays(7))
        XCTAssertEqual(all.map(\.date), ["2026-01-01", "2026-01-06"])
        XCTAssertEqual(all.map(\.label), ["築基初期", "築基中期"])
        XCTAssertEqual(all.map(\.stageRank), [0, 1])
        XCTAssertEqual(all.map(\.isFirst), [true, false])
        XCTAssertEqual(all.map(\.daysSincePrevious), [0, 5])
        XCTAssertEqual(all.map(\.points), [10, 60])
        let top = try Formulas.realmMax(
            lifts: squatDays(7), measurements: [], heightCm: nil, sex: nil
        )
        XCTAssertEqual(top, 0)
    }

    func test同一天有量測又有修煉只記一筆() throws {
        // 那天結束時：體魄 695 + 小成 150 + 道行 10 = 855，金丹初期
        let body = [weighing(70, bodyFat: 18, on: "2026-01-01", lean: foundationLateLean)]
        let all = try records([lift(.squat, kg: 60, on: "2026-01-01")], body)
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.label, "金丹初期")
        XCTAssertEqual(all.first?.points, 855)
        XCTAssertEqual(all.first?.isFirst, true)
    }

    func test一天跳過好幾期也只記那天到的那一期() throws {
        // 體脂超標那天有紀錄、修為 0；十天後化境 750 + 10 = 760，跳過築基中期直接到築基後期
        let heavy = [weighing(80, bodyFat: 24, on: "2026-01-01")]
        let all = try records([lift(.squat, kg: 125, on: "2026-01-11")], heavy)
        XCTAssertEqual(all.map(\.label), ["築基初期", "築基後期"])
        XCTAssertEqual(all.map(\.points), [0, 760])
        XCTAssertEqual(all.map(\.daysSincePrevious), [0, 10])
    }

    func test補登更早的一筆突破紀錄整個重算() throws {
        let body = [weighing(70, bodyFat: 18, on: "2026-02-01", lean: foundationLateLean)]
        let later = lift(.squat, kg: 60, on: "2026-02-10")
        let before = try records([later], body)
        XCTAssertEqual(before.map(\.date), ["2026-02-01", "2026-02-10"])
        XCTAssertEqual(before.map(\.label), ["築基後期", "金丹初期"])
        XCTAssertEqual(before.map(\.points), [695, 855])
        // 補登 1 月 15 日：那天 150 + 10 = 160；2 月 1 日加體魄 695 就到 855
        let after = try records([later, lift(.squat, kg: 60, on: "2026-01-15")], body)
        XCTAssertEqual(after.map(\.date), ["2026-01-15", "2026-02-01"])
        XCTAssertEqual(after.map(\.label), ["築基中期", "金丹初期"])
        XCTAssertEqual(after.map(\.daysSincePrevious), [0, 17])
    }

    func test功法的比值拿全部量測找體重量測在後面也找得到() throws {
        // 1 月 5 日沒帶體重，2 月 1 日才量：那天的功法照樣用 70 公斤算，小成 150
        let body = [weighing(70, bodyFat: 18, on: "2026-02-01", lean: foundationLateLean)]
        let early = lift(.squat, kg: 60, on: "2026-01-05", bodyweightKg: nil)
        XCTAssertEqual(try records([early], body).map(\.points), [160, 855])
    }

    func test現在的修為跟最後一筆突破走的是同一趟() throws {
        let body = [weighing(70, bodyFat: 18, on: "2026-02-01", lean: foundationLateLean)]
        let squat = lift(.squat, kg: 60, on: "2026-02-10")
        let bench = lift(.bench, kg: 40, on: "2026-02-11")
        let lifts = [squat, bench]
        let total = try cultivation(lifts, body).total
        // 道行 20 + 深蹲 150 + 臥推 50 + 體魄 695
        XCTAssertEqual(total, 915)
        XCTAssertEqual(Formulas.realmOf(points: total).label, try records(lifts, body).last?.label)
    }

    func test日期壞掉時丟錯誤不會安靜算錯() {
        let badLift = lift(.squat, kg: 60, on: "2026/01/01")
        XCTAssertThrowsError(try records([badLift])) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
        let badBody = [weighing(70, bodyFat: 18, on: "2026-1-5")]
        XCTAssertThrowsError(try cultivation([], badBody)) { error in
            XCTAssertEqual(error as? RencanError, .invalidDate)
        }
    }
}
