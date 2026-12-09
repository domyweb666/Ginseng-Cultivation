import Foundation

// 修為制（2026-12-09 多米定，規則全文在 .vibe/修為制規則.md）。
// 境界不再只看 FFMI，改看修為：修為 = 道行 + 功法 + 體魄。真實數據只決定走得多快，不再是門檻。
//   1. 道行：有記修煉的日子，一天 10 點，同一天記幾筆都只算一天。
//   2. 功法：每門功法歷來比值最高那筆的等級換成點數，加起來。要有體重、選了性別才有。
//   3. 體魄：體脂在門檻內的量測各算一次「最近三次平均」的 FFMI（RealmAverage.swift），
//      查同性別的參考表得到贏過幾成有在練的人，換成 1000 ×（−ln(1 − 比例)），取歷來最高。
//      要有身高、選了性別才有。2026-12-10 改第三代，之前是（FFMI − 17.5）× 300，女性先換男性等值。
// 三份都只看歷來最高，所以不刪紀錄修為就只會增加，境界不會降。
// 體脂超過門檻（根基不穩）不擋境界，只是那一次量測不算進體魄，道行和功法照算。
// 有任何一筆紀錄就有境界，修為 0 是築基初期；一筆修煉、一筆量測都沒有才是沒有境界。
// 突破紀錄與現在的修為是同一趟算出來的（cultivationHistory）：把有紀錄的日子由早到晚走一遍，
// 三份邊走邊累加，不是每一天重算全部，幾千筆修煉也只走一遍。
// 這些算法是 app 自己的；網頁版還是舊規則，沒有答案可以對。
// 從 Formulas.swift 拆出來只因為 SwiftLint 一個檔最多 400 行；它仍是 Formulas 的一部分。

/// 修為的三份，加起來是 total。
public struct Cultivation: Equatable {
    /// 道行：累計修煉天數換的。
    public let dayPoints: Int
    /// 功法：每門功法歷來最高的等級換的。
    public let movePoints: Int
    /// 體魄：歷來最高的 FFMI 換的。
    public let physiquePoints: Int

    public var total: Int { dayPoints + movePoints + physiquePoints }
}

/// 把有紀錄的日子走一遍的結果。
struct CultivationHistory: Equatable {
    /// 每一次到達更高的期別，由早到晚。一筆修煉、一筆量測都沒有時是空的。
    let breakthroughs: [Breakthrough]
    /// 走到最後一天的修為。
    let cultivation: Cultivation
}

/// 走到某一天為止累計的三份。
private struct CultivationTally {
    var trainDayCount = 0
    var levelByMove: [MoveKey: Int] = [:]
    var physiquePoints = 0

    var cultivation: Cultivation {
        let movePoints = levelByMove.values.reduce(0) { $0 + Tables.moveLevelPoints[$1] }
        return Cultivation(
            dayPoints: trainDayCount * Tables.pointsPerTrainDay, movePoints: movePoints,
            physiquePoints: physiquePoints
        )
    }

    /// 只往上不往下：功法看的是歷來最高的等級。
    mutating func raise(levels: [MoveKey: Int]) {
        for (move, level) in levels where level > levelByMove[move, default: 0] {
            levelByMove[move] = level
        }
    }
}

extension Formulas {
    private static let minimumStagePercent: Double = 2
    private static let fullStagePercent: Double = 100
    /// 還沒有任何突破時拿來比的期別序號，比築基初期的 0 低。
    private static let noStageRank = -1

    // MARK: 修為

    /// 現在的修為。一筆紀錄都沒有時三份都是 0。日期壞掉時丟 RencanError.invalidDate。
    public static func cultivation(
        lifts: [LiftEntry], measurements: [MeasurementEntry], heightCm: Double?, sex: Sex?
    ) throws -> Cultivation {
        let history = try cultivationHistory(
            lifts: lifts, byDate: MeasurementsByDate(measurements), heightCm: heightCm, sex: sex
        )
        return history.cultivation
    }

    /// 修為到了哪一期。位置在門檻表裡的最後一個「到了」的就是；負數當成 0。
    public static func realmOf(points: Int) -> RealmStanding {
        let thresholds = Tables.stageThresholds
        let stageRank = thresholds.lastIndex { points >= $0 } ?? 0
        let nextRank = stageRank + 1
        return RealmStanding(
            realmIndex: stageRank / Tables.stages.count,
            stageIndex: stageRank % Tables.stages.count,
            nextPoints: nextRank < thresholds.count ? thresholds[nextRank] : nil,
            fromPoints: thresholds[stageRank]
        )
    }

    /// 距下一期還差多少修為；已是飛升後期回 nil。
    public static func nextStageGap(points: Int) -> StageGap? {
        guard let nextPoints = realmOf(points: points).nextPoints else { return nil }
        return StageGap(
            nextLabel: realmOf(points: nextPoints).label, pointsNeeded: max(0, nextPoints - points)
        )
    }

    /// 這一期走了百分之幾（境界頁的進度條）。最少畫 2，才看得到一點點；沒有下一期就是滿的。
    public static func stageProgressPercent(points: Int, standing: RealmStanding) -> Double {
        guard let nextPoints = standing.nextPoints else { return fullStagePercent }
        let span = Double(nextPoints - standing.fromPoints)
        let raw = Double(points - standing.fromPoints) / span * fullStagePercent
        return max(minimumStagePercent, min(fullStagePercent, raw))
    }

    /// 突破紀錄：有紀錄的日子由早到晚，那天結束時的修為到了更高的期別就記一筆。
    /// 第一筆是入道起點。體脂超過門檻的量測日也算有紀錄，只是不加體魄。
    public static func breakthroughs(
        lifts: [LiftEntry], measurements: [MeasurementEntry], heightCm: Double?, sex: Sex?
    ) throws -> [Breakthrough] {
        let history = try cultivationHistory(
            lifts: lifts, byDate: MeasurementsByDate(measurements), heightCm: heightCm, sex: sex
        )
        return history.breakthroughs
    }

    /// 曾到達的最高大境界序號；一筆修煉、一筆量測都沒有回 Tables.noRealmIndex。
    public static func realmMax(
        lifts: [LiftEntry], measurements: [MeasurementEntry], heightCm: Double?, sex: Sex?
    ) throws -> Int {
        let all = try breakthroughs(
            lifts: lifts, measurements: measurements, heightCm: heightCm, sex: sex
        )
        guard let top = all.last else { return Tables.noRealmIndex }
        return top.stageRank / Tables.stages.count
    }

    /// 一個 FFMI 換幾點體魄：查同性別參考表得到 share，1000 ×（−ln(1 − share)），無條件捨去。
    /// share 夾在 99.8% 以下，所以最多 6214 點。
    static func physiquePoints(ffmi: Double, sex: Sex) -> Int {
        // 算不出數字（身高是 0 之類）就當沒有這一份。
        guard ffmi.isFinite else { return 0 }
        let share = min(physiqueShare(ffmi: ffmi, sex: sex), Tables.physiqueShareCap)
        let raw = -log(1 - share) * Tables.physiquePointsScale
        return Int(max(0, raw.rounded(.down)))
    }

    /// 這個 FFMI 贏過幾成有在練的同性別的人（0 到 1）：參考表兩點之間直線內插，
    /// 第一點以下是 0，最後一點以上照最後一點。
    static func physiqueShare(ffmi: Double, sex: Sex) -> Double {
        let table = sex.physiqueReference
        guard let first = table.first, ffmi > first.ffmi else { return 0 }
        for (lower, upper) in zip(table, table.dropFirst()) where ffmi <= upper.ffmi {
            let fraction = (ffmi - lower.ffmi) / (upper.ffmi - lower.ffmi)
            return lower.share + (upper.share - lower.share) * fraction
        }
        return table.last?.share ?? 0
    }

    // MARK: 走一遍

    /// 突破紀錄與現在的修為，一趟算完。measurements 是排好的全部量測：
    /// 功法的比值照舊拿全部量測去找那天的體重，不是只看那天以前的。
    static func cultivationHistory(
        lifts: [LiftEntry], byDate measurements: MeasurementsByDate, heightCm: Double?, sex: Sex?
    ) throws -> CultivationHistory {
        let liftDays = Set(lifts.map(\.date))
        let days = try numberedDays(liftDays.union(measurements.entries.map(\.date)))
        let levelsByDay = moveLevelsByDay(lifts: lifts, byDate: measurements, sex: sex)
        let physiqueByDay = try physiquePointsByDay(
            measurements.entries, heightCm: heightCm, sex: sex
        )
        var tally = CultivationTally()
        var records: [Breakthrough] = []
        var previousNumber: Int?
        for (day, number) in days {
            if liftDays.contains(day) { tally.trainDayCount += 1 }
            if let levels = levelsByDay[day] { tally.raise(levels: levels) }
            tally.physiquePoints = max(tally.physiquePoints, physiqueByDay[day] ?? 0)
            let points = tally.cultivation.total
            let standing = realmOf(points: points)
            // 同一天不管記了幾筆，只看那天結束時的修為，所以一天最多記一次突破。
            guard standing.stageRank > (records.last?.stageRank ?? noStageRank) else { continue }
            let daysSincePrevious = number - (previousNumber ?? number)
            records.append(
                Breakthrough(
                    date: day, stageRank: standing.stageRank, label: standing.label,
                    isFirst: records.isEmpty, daysSincePrevious: daysSincePrevious, points: points
                )
            )
            previousNumber = number
        }
        return CultivationHistory(breakthroughs: records, cultivation: tally.cultivation)
    }

    /// 日期由早到晚，帶著各自的天數。照天數排，順便把壞掉的日期擋下來（丟 invalidDate）。
    private static func numberedDays(_ days: Set<String>) throws -> [(day: String, number: Int)] {
        let numbered = try days.map { day in (day: day, number: try dayNumber(of: day)) }
        return numbered.sorted { $0.number < $1.number }
    }

    /// 每個修煉日、每門功法那天做到的最高等級。沒選性別就沒有這一份；
    /// 某一筆沒有體重可算（liftCalc 回 nil）就不計。
    private static func moveLevelsByDay(
        lifts: [LiftEntry], byDate measurements: MeasurementsByDate, sex: Sex?
    ) -> [String: [MoveKey: Int]] {
        guard let sex else { return [:] }
        var levelsByDay: [String: [MoveKey: Int]] = [:]
        for lift in lifts {
            guard let calc = liftCalc(lift, byDate: measurements) else { continue }
            let level = moveLevel(move: calc.move, ratio: calc.ratio, sex: sex)
            let current = levelsByDay[lift.date]?[lift.move] ?? 0
            levelsByDay[lift.date, default: [:]][lift.move] = max(current, level)
        }
        return levelsByDay
    }

    /// 每個量測日的體魄分：那天體脂在門檻內的量測，各自三次平均換成的點數裡最高的。
    /// 沒填身高、沒選性別就沒有這一份。entries 要照 byDate 排好。
    private static func physiquePointsByDay(
        _ entries: [MeasurementEntry], heightCm: Double?, sex: Sex?
    ) throws -> [String: Int] {
        guard let heightCm, let sex else { return [:] }
        let stable = entries.filter { isWithinBodyFatLimit($0, sex: sex) }
        var pointsByDay: [String: Int] = [:]
        for (index, measurement) in stable.enumerated() {
            let average = try leanAverage(of: measurement, earlier: stable[..<index])
            let averageFFMI = ffmi(leanMassKg: average.leanMassKg, heightCm: heightCm)
            let points = physiquePoints(ffmi: averageFFMI, sex: sex)
            pointsByDay[measurement.date] = max(pointsByDay[measurement.date] ?? 0, points)
        }
        return pointsByDay
    }
}
