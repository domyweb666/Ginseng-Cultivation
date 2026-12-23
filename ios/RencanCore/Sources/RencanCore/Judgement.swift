import Foundation

// 慶祝判定（片 B3）：記一筆修煉是九選一，量一次體組成是四選一（境界突破再分大小）。
// 規則照 .vibe/修為制規則.md 第六節，由上往下第一個成立的就是答案。
// 底子是網頁版 index.html L520–569 的 onLift、onMeas；跟網頁版不一樣的幾處：
//   1. 功法精進改看估計 1RM 有沒有比這門功法歷來最高的還高（網頁版看比值，減重也會放）。
//   2. 體脂超過門檻是獨立的一種結果「根基不穩」（網頁版只是換一句提示）。
//   3. 沒有任何體重可用時不算等級與突破，精進直接比公斤數（網頁版用 65 公斤硬算）。
//   4. 男女的體脂門檻、功法門檻、體魄換算不同，由 sex 決定（片 B5，.vibe/女性版規則.md）。
//   5. 多了引氣入體與出關（2026-11-25 多米定，由來在 .vibe/研究對照-2026-11-25.md）。
//   6. 2026-12-09 改修為制（Cultivation.swift）：境界看修為，記一筆修煉也會讓境界往上，
//      所以修煉多了境界突破、大境界突破兩種結果；踏入仙途改成「第一筆紀錄是量測」，
//      不再是第一筆體脂在門檻內的量測；體脂超標不擋境界，只是那次量測不算進體魄。
//   7. 補登（日期比上一次突破那天早）不放境界突破的煙火，修煉與量測都一樣。
// 這裡只回答「這次是哪一種」和畫面要寫的數字，不碰畫面、震動、資料庫。

/// 記一筆修煉的九種結果，由上往下第一個成立的就是答案。
public enum LiftOutcome: Equatable {
    /// 大境界突破：存完的大境界比存之前高，而且不是補登。全螢幕煙火。
    case majorBreakthrough
    /// 宗門晉升：這筆讓宗門身分變了。全螢幕煙火。
    case sectPromotion
    /// 引氣入體：第一筆修煉，以前一筆都沒有。全螢幕煙火。
    case firstLift
    /// 境界突破：存完的期別比存之前高，而且不是補登。全螢幕煙火。
    case breakthrough
    /// 功法突破：比值跨過下一階門檻。全螢幕煙火。
    case levelUp
    /// 功法精進：估計 1RM 比這門功法歷來最高的還高。
    /// 2026-12-20 手感層起不放全螢幕煙火，改成小提示加重震一下（表單上槓鈴先彎給你看）。
    case personalBest
    /// 出關：比歷來最晚那筆晚 21 天以上（含）。全螢幕煙火。
    case returned
    /// 開練：這門功法以前一筆都沒有。小提示。
    case firstRecord
    /// 修煉 +1。小提示。
    case logged
}

public struct LiftJudgement: Equatable {
    public let outcome: LiftOutcome
    /// 這筆的估計 1RM 與比值；沒有任何體重可用時為 nil。
    public let calc: LiftCalc?
    /// 這筆算出來的等級（0 是未入門）；沒有體重時為 nil。
    public let level: Int?
    /// 這筆有沒有讓等級升一階。宗門晉升時畫面會順便提一句。
    public let isLevelUp: Bool
    /// 比歷來最高的估計 1RM 多幾公斤；沒有更高時為 nil。
    public let gainKg: Double?
    /// 這筆是不是出關後的第一筆。結果是晉升、突破、精進時也會是 true，畫面多寫一行。
    public let isReturn: Bool
    public let trainDaysAfter: Int
    public let sectAfter: SectStatus
    /// 存完這筆之後的境界。
    public let standing: RealmStanding
    /// 距上一次突破幾天；只有結果是境界突破、大境界突破時有值。
    public let daysSincePrevious: Int?
}

/// 量一次體組成的四種結果（境界突破再分大小，所以有五個）。
public enum MeasurementOutcome: Equatable {
    /// 根基不穩：體脂超過門檻。境界照算，只是這次不算進體魄；不放煙火。
    case unstable
    /// 踏入仙途：存之前一筆修煉、一筆量測都沒有。全螢幕煙火。
    case enteredPath
    /// 境界突破：存完的期別比存之前高，而且不是補登。全螢幕煙火。
    case breakthrough
    /// 大境界突破：突破的同時跨進新的大境界。全螢幕煙火。
    case majorBreakthrough
    /// 結算：以上都不是，含補登過去日期。小提示。
    case settled
}

public struct MeasurementJudgement: Equatable {
    public let outcome: MeasurementOutcome
    /// 這一次自己的 FFMI。
    public let ffmi: Double
    /// 最近三次平均的 FFMI，體魄照它算。
    public let averageFFMI: Double
    /// 平均了幾次。
    public let averageCount: Int
    /// 存完這筆之後的境界。
    public let standing: RealmStanding
    /// 距上一次突破幾天；只有結果是境界突破、大境界突破時有值。
    public let daysSincePrevious: Int?
    /// 宗門身分因為這筆升了的話是新的身分；只有放煙火的結果會帶。
    public let promotedSectTitle: String?
}

public enum Judgement {
    /// 比大小時的容許誤差，跟網頁版 onLift 的 1e-6 一樣。表單預覽「會不會破紀錄」也用它（MoveCard.isRecord）。
    static let epsilon = 1e-6

    /// 這筆修煉跟同一門功法以前的紀錄比起來怎麼樣。
    private struct MoveProgress {
        /// 這個和 level 在從沒量過體重時是 nil。
        let calc: LiftCalc?
        let level: Int?
        let isFirst: Bool
        let isLevelUp: Bool
        let gainKg: Double?
    }

    /// 存一筆之前與之後的境界。
    private struct RealmStep {
        /// 存完之後的境界。
        let standing: RealmStanding
        /// 存之前的最高大境界；一筆紀錄都沒有是 Tables.noRealmIndex。
        let realmIndexBefore: Int
        /// 期別比存之前高、而且不是補登時，距上一次突破幾天；其他時候是 nil。
        let daysSincePrevious: Int?

        var isBreakthrough: Bool { daysSincePrevious != nil }
        var isMajorBreakthrough: Bool { isBreakthrough && standing.realmIndex > realmIndexBefore }
    }

    /// 記一筆修煉是哪一種。lifts 是存這筆之前的全部修煉。
    public static func liftOutcome(
        new lift: LiftEntry, before lifts: [LiftEntry], measurements: [MeasurementEntry],
        heightCm: Double, sex: Sex
    ) throws -> LiftJudgement {
        let daysBefore = Formulas.trainDays(lifts: lifts)
        let isNewDay = !lifts.contains { $0.date == lift.date }
        let daysAfter = isNewDay ? daysBefore + 1 : daysBefore
        let history = try Formulas.breakthroughs(
            lifts: lifts, measurements: measurements, heightCm: heightCm, sex: sex
        )
        let after = try Formulas.cultivation(
            lifts: lifts + [lift], measurements: measurements, heightCm: heightCm, sex: sex
        )
        let step = try realmStep(on: lift.date, before: history, pointsAfter: after.total)
        // 宗門看最高大境界：存之前與存完各看各的，這筆把境界推上去也算晉升。
        let sectBefore = Formulas.sectOf(trainDays: daysBefore, realmIndex: step.realmIndexBefore)
        let sectAfter = Formulas.sectOf(trainDays: daysAfter, realmIndex: step.standing.realmIndex)
        let progress = moveProgress(
            new: lift, before: lifts, measurements: measurements, sex: sex
        )
        let isReturn = try Formulas.isReturn(on: lift.date, after: lifts)
        let outcome = pick(
            step: step, isSectChanged: sectAfter.title != sectBefore.title,
            isFirstLift: lifts.isEmpty, isReturn: isReturn, progress: progress
        )
        let isRealmOutcome = outcome == .breakthrough || outcome == .majorBreakthrough
        return LiftJudgement(
            outcome: outcome, calc: progress.calc, level: progress.level,
            isLevelUp: progress.isLevelUp, gainKg: progress.gainKg, isReturn: isReturn,
            trainDaysAfter: daysAfter, sectAfter: sectAfter, standing: step.standing,
            daysSincePrevious: isRealmOutcome ? step.daysSincePrevious : nil
        )
    }

    /// 白話表由上往下：大境界突破、宗門晉升、引氣入體、境界突破、功法突破、功法精進、出關、
    /// 開練、修煉 +1。
    private static func pick(
        step: RealmStep, isSectChanged: Bool, isFirstLift: Bool, isReturn: Bool,
        progress: MoveProgress
    ) -> LiftOutcome {
        if step.isMajorBreakthrough { return .majorBreakthrough }
        if isSectChanged { return .sectPromotion }
        if isFirstLift { return .firstLift }
        if step.isBreakthrough { return .breakthrough }
        if progress.isLevelUp { return .levelUp }
        if progress.gainKg != nil { return .personalBest }
        if isReturn { return .returned }
        return progress.isFirst ? .firstRecord : .logged
    }

    /// 這筆讓境界走了多少。date 是新那筆的日期，before 是存之前的突破紀錄，pointsAfter 是存完的修為。
    private static func realmStep(
        on date: String, before: [Breakthrough], pointsAfter: Int
    ) throws -> RealmStep {
        let standing = Formulas.realmOf(points: pointsAfter)
        // 存之前一筆紀錄都沒有：那是引氣入體或踏入仙途，不算境界突破。
        guard let top = before.last else {
            return RealmStep(
                standing: standing, realmIndexBefore: Tables.noRealmIndex, daysSincePrevious: nil
            )
        }
        let realmIndexBefore = top.stageRank / Tables.stages.count
        // 日期早於上次突破那天就是補登，不放煙火。
        guard standing.stageRank > top.stageRank, date >= top.date else {
            return RealmStep(
                standing: standing, realmIndexBefore: realmIndexBefore, daysSincePrevious: nil
            )
        }
        let days = try Formulas.daysBetween(top.date, date)
        return RealmStep(
            standing: standing, realmIndexBefore: realmIndexBefore, daysSincePrevious: days
        )
    }

    private static func moveProgress(
        new lift: LiftEntry, before lifts: [LiftEntry], measurements: [MeasurementEntry],
        sex: Sex
    ) -> MoveProgress {
        let sorted = MeasurementsByDate(measurements)
        guard let calc = Formulas.liftCalc(lift, byDate: sorted) else {
            // 開練那句要寫目前哪一階，沒體重寫不出來，所以這門第一筆不算開練，是修煉 +1。
            return MoveProgress(
                calc: nil, level: nil, isFirst: false, isLevelUp: false,
                gainKg: unweighedGainKg(new: lift, before: lifts)
            )
        }
        let level = Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: sex)
        let earlier = lifts.filter { $0.move == lift.move }.compactMap {
            Formulas.liftCalc($0, byDate: sorted)
        }
        let bestRatio = earlier.map(\.ratio).max()
        let bestOneRepMaxKg = earlier.map(\.estimatedOneRepMaxKg).max()
        guard let bestRatio, let bestOneRepMaxKg else {
            return MoveProgress(
                calc: calc, level: level, isFirst: true, isLevelUp: false, gainKg: nil
            )
        }
        // 功法突破看比值（減重跨過門檻也算），功法精進看 1RM 本身（減重不算）。
        let previousLevel = Formulas.moveLevel(move: calc.move, ratio: bestRatio, sex: sex)
        let gainKg = calc.estimatedOneRepMaxKg - bestOneRepMaxKg
        return MoveProgress(
            calc: calc, level: level, isFirst: false, isLevelUp: level > previousLevel,
            gainKg: gainKg > epsilon ? gainKg : nil
        )
    }

    /// 從沒量過體重時的精進：估計 1RM 直接拿槓上的公斤數比。
    /// 自重功法沒體重算不出 1RM、這門以前沒紀錄就沒得比，這兩種都是 nil。
    private static func unweighedGainKg(
        new lift: LiftEntry, before lifts: [LiftEntry]
    ) -> Double? {
        let move = Tables.moves.first { $0.key == lift.move }
        guard let move, !move.usesBodyweight else { return nil }
        let earlier = lifts.filter { $0.move == lift.move }
        let best = earlier.map { Formulas.e1rm(loadKg: $0.kg, reps: $0.reps) }.max()
        guard let best else { return nil }
        let gainKg = Formulas.e1rm(loadKg: lift.kg, reps: lift.reps) - best
        return gainKg > epsilon ? gainKg : nil
    }

    /// 量一次體組成是哪一種。measurements 是存這筆之前的全部量測。
    public static func measurementOutcome(
        new measurement: MeasurementEntry, before measurements: [MeasurementEntry],
        lifts: [LiftEntry], heightCm: Double, sex: Sex
    ) throws -> MeasurementJudgement {
        let leanMassKg = Formulas.leanOf(measurement)
        // 同一天的那筆會被這筆蓋掉，算「存完之後」要先拿掉。
        let after = measurements.filter { $0.date != measurement.date } + [measurement]
        let average = try Formulas.leanAverage(of: measurement, among: after, sex: sex)
        let history = try Formulas.breakthroughs(
            lifts: lifts, measurements: measurements, heightCm: heightCm, sex: sex
        )
        let cultivation = try Formulas.cultivation(
            lifts: lifts, measurements: after, heightCm: heightCm, sex: sex
        )
        let step = try realmStep(
            on: measurement.date, before: history, pointsAfter: cultivation.total
        )
        let outcome = pick(
            isStable: Formulas.isWithinBodyFatLimit(measurement, sex: sex),
            isFirstRecord: lifts.isEmpty && measurements.isEmpty, step: step
        )
        // 宗門那一句只有放煙火的結果會帶。
        var promoted: String?
        if outcome != .unstable && outcome != .settled {
            promoted = promotedSectTitle(
                lifts: lifts, realmBefore: step.realmIndexBefore, realmNow: step.standing.realmIndex
            )
        }
        let isRealmOutcome = outcome == .breakthrough || outcome == .majorBreakthrough
        return MeasurementJudgement(
            outcome: outcome,
            ffmi: Formulas.ffmi(leanMassKg: leanMassKg, heightCm: heightCm),
            averageFFMI: Formulas.ffmi(leanMassKg: average.leanMassKg, heightCm: heightCm),
            averageCount: average.count, standing: step.standing,
            daysSincePrevious: isRealmOutcome ? step.daysSincePrevious : nil,
            promotedSectTitle: promoted
        )
    }

    /// 白話表由上往下：根基不穩、踏入仙途、大境界突破、境界突破、結算。
    private static func pick(
        isStable: Bool, isFirstRecord: Bool, step: RealmStep
    ) -> MeasurementOutcome {
        guard isStable else { return .unstable }
        if isFirstRecord { return .enteredPath }
        if step.isMajorBreakthrough { return .majorBreakthrough }
        return step.isBreakthrough ? .breakthrough : .settled
    }

    /// 這筆量測讓最高境界變高、宗門身分跟著升的話，回新的身分。
    private static func promotedSectTitle(
        lifts: [LiftEntry], realmBefore: Int, realmNow: Int
    ) -> String? {
        let days = Formulas.trainDays(lifts: lifts)
        let before = Formulas.sectOf(trainDays: days, realmIndex: realmBefore)
        let after = Formulas.sectOf(trainDays: days, realmIndex: max(realmBefore, realmNow))
        return after.title == before.title ? nil : after.title
    }
}

extension Judgement {
    /// 那一天有沒有哪一門破了紀錄：估計 1RM 比那天以前最高的還高，跟「功法精進」同一個算法。
    /// 第一次練的那一門沒得比，不算；同一天的互相不比。
    static func isRecordDay(
        _ day: String, lifts: [LiftEntry], byDate weights: MeasurementsByDate
    ) -> Bool {
        let earlier = Dictionary(grouping: lifts.filter { $0.date < day }, by: \.move)
        return lifts.contains { lift in
            guard lift.date == day, let before = earlier[lift.move] else { return false }
            guard let calc = Formulas.liftCalc(lift, byDate: weights) else {
                return unweighedGainKg(new: lift, before: before) != nil
            }
            let best = before.compactMap {
                Formulas.liftCalc($0, byDate: weights)?.estimatedOneRepMaxKg
            }.max()
            guard let best else { return false }
            return calc.estimatedOneRepMaxKg - best > epsilon
        }
    }
}
