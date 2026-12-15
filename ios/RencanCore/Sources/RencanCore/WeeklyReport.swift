import Foundation

// 週報（2026-12-15 多米同意的規則）：看「今天那週的上一週」週一到週日，週日之後記的一律不算，
// 同一週的週報什麼時候打開都一樣。量測也只看週日以前的，不然後來量的體重會改到舊週報的推估 1RM。
// 週一的算法跟 Formulas.daysThisWeek 一樣（測試逐天對過）；日期壞掉照 dayNumber 丟 invalidDate。
// 發現照順序取第一個成立的：破紀錄、好久沒碰、推拉失衡、持平。數字都在 Tables 檔尾「週報」那段。

/// 週報的長短：那週練了 3 天以上是 full，1、2 天是 short，0 天是 comeback。
public enum WeeklyReportKind: Equatable {
    case full
    case short
    case comeback
}

/// 這週推估最大重量進步的一門（只看 move.unit == .load 的功法）。
public struct WeeklyGain: Equatable {
    public let move: Move
    /// 這週一以前所有紀錄的最高推估 1RM。
    public let previousBestKg: Double
    /// 這週的最高推估 1RM。
    public let weekBestKg: Double
    /// 這週推估 1RM 最高的那一筆；一樣高時是先做到的那筆。
    public let lift: LiftEntry

    public var gainKg: Double { weekBestKg - previousBestKg }

    public init(move: Move, previousBestKg: Double, weekBestKg: Double, lift: LiftEntry) {
        self.move = move
        self.previousBestKg = previousBestKg
        self.weekBestKg = weekBestKg
        self.lift = lift
    }
}

/// 週報的「這週發現」。
public enum WeeklyFinding: Equatable {
    /// 這週破紀錄的功法，gainKg 大的在前，至少一門。
    case records([WeeklyGain])
    /// 練過（總共 3 筆以上）但到週日已滿 21 天沒碰。
    case untouched(move: Move, lastLift: LiftEntry)
    /// 這週推、拉各記了幾筆。
    case unbalanced(push: Int, pull: Int)
    case steady
}

/// 週報的「下週一步」。
public enum WeeklyNextStep: Equatable {
    /// 破紀錄那筆：下週同重量再做一次站穩。
    case holdWeight(lift: LiftEntry)
    /// 把這門排回來，從上次的數字開始。
    case resume(move: Move, lastLift: LiftEntry)
    /// 少的那一排一門都沒練過，請他試這一排。
    case tryGroup(MoveGroup)
    /// 持平：這週記最多筆的那門，下次多加一點。
    case addLittle(lift: LiftEntry)
}

/// 回來版的一門：上次做到哪、這次建議從哪開始。
public struct ComebackItem: Equatable {
    public let move: Move
    public let lastLift: LiftEntry
    public let suggestedKg: Double
    public let suggestedCount: Int

    public init(move: Move, lastLift: LiftEntry, suggestedKg: Double, suggestedCount: Int) {
        self.move = move
        self.lastLift = lastLift
        self.suggestedKg = suggestedKg
        self.suggestedCount = suggestedCount
    }
}

public struct WeeklyReport: Equatable {
    /// 那週的週一，yyyy-MM-dd。
    public let weekStart: String
    /// 那週的週日。
    public let weekEnd: String
    public let kind: WeeklyReportKind
    public let trainDays: Int
    /// 再前一週的修煉天數。
    public let previousTrainDays: Int
    /// 這週碰到幾門（不重複）。
    public let moveCount: Int
    public let topGain: WeeklyGain?
    /// comeback 時一律 .steady（畫面不顯示）。
    public let finding: WeeklyFinding
    /// comeback 時 nil，其他一定有。
    public let nextStep: WeeklyNextStep?
    /// 週日（含）以前最後一次修煉的日子；一筆都沒有是 nil。
    public let lastTrainedDate: String?
    /// 只有 comeback 有，最多 3 門；其他是 []。
    public let comeback: [ComebackItem]

    public init(
        weekStart: String, weekEnd: String, kind: WeeklyReportKind, trainDays: Int,
        previousTrainDays: Int, moveCount: Int, topGain: WeeklyGain?, finding: WeeklyFinding,
        nextStep: WeeklyNextStep?, lastTrainedDate: String?, comeback: [ComebackItem]
    ) {
        self.weekStart = weekStart
        self.weekEnd = weekEnd
        self.kind = kind
        self.trainDays = trainDays
        self.previousTrainDays = previousTrainDays
        self.moveCount = moveCount
        self.topGain = topGain
        self.finding = finding
        self.nextStep = nextStep
        self.lastTrainedDate = lastTrainedDate
        self.comeback = comeback
    }
}

/// 一筆修煉跟它的天數（從 1970-01-01 起算），比日子不用每次重算。
private struct DatedLift {
    let lift: LiftEntry
    let day: Int

    /// 排先後用：先比日期，同一天比建立時間。
    var moment: (Int, Int) { (day, lift.createdAtMs) }
}

/// 一門功法在那週週日（含）以前的全部紀錄。
private struct MoveHistory {
    let move: Move
    /// 在 Tables.moves 的位置，其他都一樣時照它排。
    let order: Int
    let lifts: [DatedLift]
    /// 日期最晚、同一天建立時間最大的一筆。
    let last: DatedLift

    func during(_ days: ClosedRange<Int>) -> [DatedLift] {
        lifts.filter { days.contains($0.day) }
    }
}

public enum WeeklyReporter {
    private static let daysPerWeek = 7
    /// 1970-01-01 是星期四，加 3 之後除以 7 的餘數就是「離星期一幾天」（同 Formulas.daysThisWeek）。
    private static let epochToMondayShift = 3
    /// dayNumber 只收四位數的年份，反過來也只吐四位數的。
    private static let fourDigitYears = 0...9999

    /// today 那週的上一週的週報。那週週日（含）以前一筆修煉都沒有（新手）回 nil。
    public static func report(
        lifts: [LiftEntry], measurements: [MeasurementEntry], today: String
    ) throws -> WeeklyReport? {
        let week = try reportWeek(today: today)
        let weekEnd = week.upperBound
        let history = try dated(lifts).filter { $0.day <= weekEnd }
        guard let lastTrained = latest(history) else { return nil }
        let kept = try measurements.filter { try Formulas.dayNumber(of: $0.date) <= weekEnd }
        let histories = moveHistories(history)
        let previousWeek = (week.lowerBound - daysPerWeek)...(week.lowerBound - 1)
        let trainDays = distinctDays(history, in: week)
        let kind = reportKind(trainDays: trainDays)
        let gains = weeklyGains(histories, week: week, weights: MeasurementsByDate(kept))
        var finding = WeeklyFinding.steady
        var nextStep: WeeklyNextStep?
        var comebackItems: [ComebackItem] = []
        if kind == .comeback {
            comebackItems = comeback(histories)
        } else {
            finding = weeklyFinding(gains: gains, histories: histories, week: week)
            nextStep = suggestion(after: finding, histories: histories, week: week)
        }
        let weekMoves = Set(history.filter { week.contains($0.day) }.map(\.lift.move))
        return try WeeklyReport(
            weekStart: dateString(dayNumber: week.lowerBound),
            weekEnd: dateString(dayNumber: weekEnd), kind: kind, trainDays: trainDays,
            previousTrainDays: distinctDays(history, in: previousWeek),
            moveCount: weekMoves.count, topGain: gains.first, finding: finding,
            nextStep: nextStep, lastTrainedDate: lastTrained.lift.date, comeback: comebackItems
        )
    }

    /// Formulas.dayNumber 的反函式：天數換回「yyyy-MM-dd」。用 Howard Hinnant 的 civil_from_days，
    /// 跟 dayNumber 同一套純整數算法，不靠時區與 Calendar。式子裡的數字是那個算法本身的常數。
    static func dateString(dayNumber: Int) throws -> String {
        let shifted = dayNumber + 719_468
        let era = (shifted >= 0 ? shifted : shifted - 146_096) / 146_097
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shiftedMonth = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * shiftedMonth + 2) / 5 + 1
        let month = shiftedMonth < 10 ? shiftedMonth + 3 : shiftedMonth - 9
        let year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
        guard fourDigitYears.contains(year) else { throw RencanError.invalidDate }
        let parts = [padded(year, width: 4), padded(month, width: 2), padded(day, width: 2)]
        return parts.joined(separator: "-")
    }

    private static func padded(_ number: Int, width: Int) -> String {
        let digits = String(number)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// today 那週的上一週，週一到週日的天數。
    private static func reportWeek(today: String) throws -> ClosedRange<Int> {
        let todayNumber = try Formulas.dayNumber(of: today)
        // 餘數再加 7 取一次，1970 年以前的日期（負的天數）也算得對。
        let remainder = (todayNumber + epochToMondayShift) % daysPerWeek
        let thisMonday = todayNumber - (remainder + daysPerWeek) % daysPerWeek
        return (thisMonday - daysPerWeek)...(thisMonday - 1)
    }

    private static func dated(_ lifts: [LiftEntry]) throws -> [DatedLift] {
        try lifts.map { try DatedLift(lift: $0, day: Formulas.dayNumber(of: $0.date)) }
    }

    /// 日期最晚的一筆，同一天取建立時間最大的。
    private static func latest(_ lifts: [DatedLift]) -> DatedLift? {
        lifts.max { $0.moment < $1.moment }
    }

    private static func distinctDays(_ lifts: [DatedLift], in days: ClosedRange<Int>) -> Int {
        Set(lifts.map(\.day).filter { days.contains($0) }).count
    }

    private static func reportKind(trainDays: Int) -> WeeklyReportKind {
        if trainDays >= Tables.weeklyFullMinDays { return .full }
        return trainDays > 0 ? .short : .comeback
    }

    /// 有紀錄的功法，照 Tables.moves 的順序。
    private static func moveHistories(_ history: [DatedLift]) -> [MoveHistory] {
        let byMove = Dictionary(grouping: history) { $0.lift.move }
        var histories: [MoveHistory] = []
        for (order, move) in Tables.moves.enumerated() {
            guard let lifts = byMove[move.key], let last = latest(lifts) else { continue }
            histories.append(MoveHistory(move: move, order: order, lifts: lifts, last: last))
        }
        return histories
    }

    /// 這週破紀錄的功法，進步多的在前；一樣多照 Tables.moves 的順序。
    private static func weeklyGains(
        _ histories: [MoveHistory], week: ClosedRange<Int>, weights: MeasurementsByDate
    ) -> [WeeklyGain] {
        let found = histories.compactMap { gain(of: $0, week: week, weights: weights) }
        // found 已照 Tables.moves 排，一樣多時比位置，不靠排序穩不穩定。
        let order = found.indices.sorted { left, right in
            let leftGain = found[left].gainKg
            let rightGain = found[right].gainKg
            return leftGain == rightGain ? left < right : leftGain > rightGain
        }
        return order.map { found[$0] }
    }

    /// 一門功法這週的進步。不是槓鈴功法、週一以前沒紀錄、沒比以前重都是 nil。
    private static func gain(
        of history: MoveHistory, week: ClosedRange<Int>, weights: MeasurementsByDate
    ) -> WeeklyGain? {
        guard history.move.unit == .load else { return nil }
        let earlier = history.lifts.filter { $0.day < week.lowerBound }
        guard let previous = heaviest(earlier, weights: weights) else { return nil }
        guard let current = heaviest(history.during(week), weights: weights) else { return nil }
        let previousKg = previous.estimatedOneRepMaxKg
        let weekKg = current.estimatedOneRepMaxKg
        guard weekKg > previousKg else { return nil }
        return WeeklyGain(
            move: history.move, previousBestKg: previousKg, weekBestKg: weekKg,
            lift: current.lift
        )
    }

    /// 推估 1RM 最高的一筆；一樣高留日子早的（先做到的那筆）。沒有體重算不出來的跳過。
    private static func heaviest(_ lifts: [DatedLift], weights: MeasurementsByDate) -> LiftCalc? {
        let ordered = lifts.sorted { $0.moment < $1.moment }
        var best: LiftCalc?
        for entry in ordered {
            guard let calc = Formulas.liftCalc(entry.lift, byDate: weights) else { continue }
            let estimatedKg = calc.estimatedOneRepMaxKg
            if let current = best, !(estimatedKg > current.estimatedOneRepMaxKg) { continue }
            best = calc
        }
        return best
    }

    private static func weeklyFinding(
        gains: [WeeklyGain], histories: [MoveHistory], week: ClosedRange<Int>
    ) -> WeeklyFinding {
        if !gains.isEmpty { return .records(gains) }
        if let stale = untouched(histories, weekEnd: week.upperBound) {
            return .untouched(move: stale.move, lastLift: stale.last.lift)
        }
        let push = weekLiftCount(histories, group: .push, week: week)
        let pull = weekLiftCount(histories, group: .pull, week: week)
        if isUnbalanced(push: push, pull: pull) { return .unbalanced(push: push, pull: pull) }
        return .steady
    }

    /// 練過（總共 3 筆以上）但到週日滿 21 天沒碰的一門。幾門都符合時取總筆數最多的，
    /// 再一樣取最後一次比較近的，再一樣照 Tables.moves 的順序。
    private static func untouched(_ histories: [MoveHistory], weekEnd: Int) -> MoveHistory? {
        let candidates = histories.filter { history in
            let isStale = weekEnd - history.last.day >= Tables.returnGapDays
            return isStale && history.lifts.count >= Tables.weeklyUntouchedMinLifts
        }
        return candidates.max { left, right in
            let leftKey = (left.lifts.count, left.last.day)
            let rightKey = (right.lifts.count, right.last.day)
            return leftKey == rightKey ? left.order > right.order : leftKey < rightKey
        }
    }

    private static func weekLiftCount(
        _ histories: [MoveHistory], group: MoveGroup, week: ClosedRange<Int>
    ) -> Int {
        histories.filter { $0.move.group == group }.map { $0.during(week).count }.reduce(0, +)
    }

    /// 多的一邊是少的一邊的 2 倍以上、而且至少 2 筆（2 比 1、2 比 0 算，1 比 0 不算）。
    private static func isUnbalanced(push: Int, pull: Int) -> Bool {
        let more = max(push, pull)
        let less = min(push, pull)
        guard more >= Tables.weeklyUnbalancedMinLifts else { return false }
        return more >= less * Tables.weeklyUnbalancedRatio
    }

    private static func suggestion(
        after finding: WeeklyFinding, histories: [MoveHistory], week: ClosedRange<Int>
    ) -> WeeklyNextStep? {
        switch finding {
        case .records(let gains):
            guard let top = gains.first else { return nil }
            return .holdWeight(lift: top.lift)
        case .untouched(let move, let lastLift):
            return .resume(move: move, lastLift: lastLift)
        case .unbalanced(let push, let pull):
            let lacking: MoveGroup = push < pull ? .push : .pull
            return rebalance(lacking, histories: histories)
        case .steady:
            return addLittle(histories, week: week)
        }
    }

    /// 少的那一排：記過的功法裡最後一次最早的那門排回來（一樣早照 Tables.moves 的順序）；
    /// 一門都沒記過就請他試這一排。
    private static func rebalance(_ group: MoveGroup, histories: [MoveHistory]) -> WeeklyNextStep {
        let sameGroup = histories.filter { $0.move.group == group }
        let earliestLast = sameGroup.min { left, right in
            (left.last.day, left.order) < (right.last.day, right.order)
        }
        guard let oldest = earliestLast else { return .tryGroup(group) }
        return .resume(move: oldest.move, lastLift: oldest.last.lift)
    }

    /// 持平：這週記最多筆的那門（一樣多照 Tables.moves 的順序）這週的最後一筆。
    private static func addLittle(
        _ histories: [MoveHistory], week: ClosedRange<Int>
    ) -> WeeklyNextStep? {
        var mostLifts: [DatedLift] = []
        for history in histories {
            let during = history.during(week)
            if during.count > mostLifts.count { mostLifts = during }
        }
        guard let last = latest(mostLifts) else { return nil }
        return .addLittle(lift: last.lift)
    }

    /// 最後一次由近到遠取前 3 門（一樣近照 Tables.moves 的順序），每門從上次打個折再開始。
    private static func comeback(_ histories: [MoveHistory]) -> [ComebackItem] {
        let recentFirst = histories.sorted { left, right in
            guard left.last.day == right.last.day else { return left.last.day > right.last.day }
            return left.order < right.order
        }
        return recentFirst.prefix(Tables.weeklyComebackMoveCount).map { comebackItem($0) }
    }

    private static func comebackItem(_ history: MoveHistory) -> ComebackItem {
        let lastLift = history.last.lift
        return ComebackItem(
            move: history.move, lastLift: lastLift,
            suggestedKg: comebackKg(lastLift, unit: history.move.unit),
            suggestedCount: comebackCount(lastLift, move: history.move)
        )
    }

    /// 槓鈴功法打九折、往下取到 2.5 公斤的倍數（槓片湊得出來），不低於 0；居家照上次的負重。
    private static func comebackKg(_ lift: LiftEntry, unit: MoveUnit) -> Double {
        guard unit == .load else { return lift.kg }
        let step = Tables.weeklyComebackKgStep
        let steps = (lift.kg * Tables.weeklyComebackFactor / step).rounded(.down)
        return max(0, steps * step)
    }

    /// 槓鈴功法次數照上次；居家次數、棒式秒數打九折往下取整，不低於這門的最小值（1）。
    private static func comebackCount(_ lift: LiftEntry, move: Move) -> Int {
        guard move.unit != .load else { return lift.reps }
        let reduced = Int((Double(lift.reps) * Tables.weeklyComebackFactor).rounded(.down))
        return max(move.countRange.lowerBound, reduced)
    }
}
