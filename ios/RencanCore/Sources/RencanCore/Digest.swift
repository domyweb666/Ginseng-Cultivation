import Foundation

// 畫面要顯示的東西，一次算好（組塊 C、D）。
// 2026-12-09 改修為制：原本的境界碑（stele）拆成兩份，realm 是境界與修為（有任何紀錄就有），
// body 是最新一筆量測的體組成（要有身高、性別、量過才有）。
// 境界頁、分析頁、小工具、Siri 都拿同一份 Digest，畫面只負責排版，不自己算（規矩檔第 1 節）。
// 數字的算法都在 Formulas；這裡只是把它們照畫面的需要組起來。
// 下一階還差幾公斤的寫法照 2026-11-15 的設計畫布（LogSheet、AnalysisGong）：
//   1RM 再加 max(1, 無條件進位(下一階門檻 × 體重 − 估計 1RM)) 公斤。
// 居家功法（2026-12-12）不講公斤，講「再做幾下」「再撐幾秒」（countToNextLevel）。

/// 體脂對根基的影響。門檻男女不同（女性各加 7 個百分點，.vibe/女性版規則.md 第二節的推法）。
public enum BodyFatGate: Equatable {
    /// 根基穩固。
    case stable
    /// 根基浮動：還沒超過門檻，但已經在門檻下面 2 個百分點以內。
    case wavering
    /// 根基不穩：超過門檻。帶「還差幾個百分點才回到門檻」。
    case unstable(overBy: Double)
}

/// 境界頁要顯示的境界與修為（修為制，Cultivation.swift）。
public struct RealmDigest: Equatable {
    /// 現在的境界。修為只增不減，所以它也是曾到過的最高一期。
    public let standing: RealmStanding
    public let cultivation: Cultivation
    /// 距下一期還差多少修為；已是飛升後期為 nil。
    public let gap: StageGap?
    /// 這一期走了百分之幾（0–100）。
    public let stagePercent: Double
}

/// 最新一筆量測的體組成數字。
public struct BodyDigest: Equatable {
    /// 日期最新的那一筆。leanMassKg、ffmi、gate 都是這一筆自己的數字。
    public let measurement: MeasurementEntry
    public let leanMassKg: Double
    /// 使用者真實的 FFMI（女性不換算）。
    public let ffmi: Double
    public let gate: BodyFatGate

    public var isStable: Bool {
        if case .unstable = gate { return false }
        return true
    }
}

/// 分析頁功法段的一張卡。
public struct MoveCard: Equatable {
    public let move: Move
    /// 比值最高的那一筆；沒有紀錄或沒有體重可算時為 nil。
    public let best: LiftCalc?
    /// 這門功法有沒有任何紀錄（有紀錄但 best 是 nil，代表還沒量過體重）。
    public let hasRecords: Bool
    public let level: Int
    /// 下一階再加幾公斤的估計 1RM；已到化境、沒有紀錄或居家功法為 nil。
    public let kgToNextLevel: Int?
    /// 居家功法下一階還要多做幾下（棒式是多撐幾秒）；已到化境、沒有紀錄或槓鈴功法為 nil。
    public let countToNextLevel: Int?
    /// 每一筆的估計 1RM（居家功法是次數或秒數），照日期排，畫走勢線用。
    public let history: [Double]
    /// 雷達圖的分數，0 到 5（Formulas.moveScore）；沒有紀錄或沒有體重可算是 0。
    public let score: Double

    public var levelName: String { Tables.levelNames[level] }
    public var nextLevelName: String? {
        level + 1 < Tables.levelNames.count ? Tables.levelNames[level + 1] : nil
    }

    /// 這門槓鈴功法歷來最高的估計 1RM（公斤）；沒有紀錄、沒有體重可算或居家功法為 nil。
    /// 跟 Judgement 判「功法精進」比的是同一個數字。
    public var bestEstimatedOneRepMaxKg: Double? {
        move.unit == .load ? history.max() : nil
    }

    /// 表單上這一組記下去會不會破這門的紀錄（估計 1RM 比歷來最高還高）。
    /// 這門還沒有紀錄時不算破紀錄：第一筆是開練。只看槓鈴功法，表單上的槓鈴靠它決定彎不彎。
    public func isRecord(_ preview: LiftPreview) -> Bool {
        guard let best = bestEstimatedOneRepMaxKg else { return false }
        return preview.estimatedOneRepMaxKg - best > Judgement.epsilon
    }
}

/// 記一筆表單底下的即時預覽。
public struct LiftPreview: Equatable {
    public let estimatedOneRepMaxKg: Double
    public let ratio: Double
    public let level: Int
    public let kgToNextLevel: Int?
    /// 居家功法下一階還要多做幾下（棒式是幾秒），槓鈴功法為 nil。
    public let countToNextLevel: Int?
    /// 0 到 5：整數部分是等級，小數部分是往下一階走了幾成（Formulas.moveScore，跟雷達圖同一個數字）。
    public let score: Double

    public var levelName: String { Tables.levelNames[level] }
    public var nextLevelName: String? {
        level + 1 < Tables.levelNames.count ? Tables.levelNames[level + 1] : nil
    }

    /// 等級刻度尺上有幾格：入門到化境，一階一格。
    public static let scaleSteps = Tables.levelNames.count - 1

    /// 這一組落在刻度尺的哪裡（0 到 1）：最左是還沒入門，最右是化境。
    public var scaleFraction: Double {
        max(0, min(1, score / Double(LiftPreview.scaleSteps)))
    }

    /// 下一階那條刻度在哪裡（0 到 1）；已到化境為 nil。這裡到 scaleFraction 之間就是還差的那一段。
    public var nextScaleFraction: Double? {
        guard nextLevelName != nil else { return nil }
        return Double(level + 1) / Double(LiftPreview.scaleSteps)
    }
}

/// FFMI 走勢圖上的一點。
public struct FFMIPoint: Equatable {
    public let date: String
    public let ffmi: Double
    /// 距第一次量測幾天（第一次是 0）。走勢圖的橫軸照它排，隔一週和隔三個月寬度才不一樣。
    public let dayOffset: Int
}

public struct Digest: Equatable {
    public let today: String
    public let measurements: [MeasurementEntry]
    public let lifts: [LiftEntry]
    public let heightCm: Double?
    public let sex: Sex?
    /// 照日期排好的量測，查某天體重時不用每次重排（MeasurementsByDate.swift）。
    private let measurementsByDate: MeasurementsByDate

    public let trainDays: Int
    public let weekCount: Int
    public let monthCount: Int
    /// 離最晚那筆修煉滿 21 天了，今天練一門就是出關。一筆都沒記過是 false。
    public let isReturnDue: Bool
    public let sect: SectStatus
    /// 一筆修煉、一筆量測都沒有時為 nil；有任何一筆就有，修為 0 是築基初期。
    public let realm: RealmDigest?
    /// 還沒量過，或還沒填身高、選性別時為 nil。
    public let body: BodyDigest?
    public let breakthroughs: [Breakthrough]
    public let ffmiHistory: [FFMIPoint]
    public let moveCards: [MoveCard]

    /// 練到大成以上的功法有幾門。
    public var accomplishedCount: Int {
        moveCards.filter { $0.level >= Digest.accomplishedLevel }.count
    }

    /// 境界頁宗門小卡右邊那句。停了一陣子回來、還沒練的人，第一屏先看到天數都還在；練一筆就換回下一步
    /// （2026-11-25 多米定）。
    public var sectLineText: String {
        isReturnDue ? "\(trainDays) 天修煉都還在" : sect.shortNext
    }

    /// 宗門小卡給旁白唸的那句，跟畫面上看到的是同一件事。
    public var sectLineSpoken: String {
        isReturnDue ? "\(trainDays) 天修煉都還在" : sect.next
    }

    /// 日期壞掉時丟 RencanError.invalidDate，畫面要顯示錯誤，不能整頁空白。
    public init(
        measurements: [MeasurementEntry], lifts: [LiftEntry], heightCm: Double?, sex: Sex?,
        today: String
    ) throws {
        self.today = today
        self.measurements = measurements
        self.lifts = lifts
        self.heightCm = heightCm
        self.sex = sex
        let measurementsByDate = MeasurementsByDate(measurements)
        self.measurementsByDate = measurementsByDate
        let days = Formulas.trainDays(lifts: lifts)
        trainDays = days
        weekCount = try Formulas.weekCount(lifts: lifts, today: today)
        monthCount = Digest.monthCount(lifts: lifts, today: today)
        isReturnDue = try Formulas.isReturn(on: today, after: lifts)
        let history = try Formulas.cultivationHistory(
            lifts: lifts, byDate: measurementsByDate, heightCm: heightCm, sex: sex
        )
        breakthroughs = history.breakthroughs
        let realmDigest = Digest.realm(history)
        realm = realmDigest
        var points: [FFMIPoint] = []
        var latest: BodyDigest?
        if let heightCm, let sex {
            let sorted = measurementsByDate.entries
            if let earliest = sorted.first {
                points = try sorted.map { measurement in
                    try Digest.point(of: measurement, heightCm: heightCm, since: earliest.date)
                }
            }
            latest = Digest.body(sorted, heightCm: heightCm, sex: sex)
        }
        ffmiHistory = points
        body = latest
        let realmIndex = realmDigest?.standing.realmIndex ?? Tables.noRealmIndex
        sect = Formulas.sectOf(trainDays: days, realmIndex: realmIndex)
        moveCards = Tables.moves.map { move in
            Digest.card(of: move, lifts: lifts, measurements: measurementsByDate, sex: sex)
        }
    }

    /// 某一筆修煉自己算出來的等級；沒有體重或沒選性別時為 nil。
    public func level(of lift: LiftEntry) -> Int? {
        guard let sex, let calc = Formulas.liftCalc(lift, byDate: measurementsByDate) else {
            return nil
        }
        return Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: sex)
    }

    /// 某一天看得到的 FFMI：那天或之前最近一次量測的（分析頁突破紀錄右邊寫這個，2026-12-13 多米說
    /// 「修為」看不懂）。那天之前沒量過、或沒填身高與性別時為 nil。日期是 yyyy-MM-dd，字串比大小就是比先後。
    public func ffmi(onOrBefore date: String) -> Double? {
        ffmiHistory.last { $0.date <= date }?.ffmi
    }

    /// 某一天能用的體重（記一筆表單用它做預覽與體重快照）。
    public func bodyweight(on date: String) -> Double? {
        Formulas.bwAt(date: date, byDate: measurementsByDate)
    }

    /// 記一筆表單的即時預覽。沒有體重時回 nil，表單改顯示「先量一次體重」。
    public static func preview(
        move: Move, kg: Double, reps: Int, bodyweightKg: Double, sex: Sex
    ) -> LiftPreview? {
        guard bodyweightKg > 0 else { return nil }
        let found = Formulas.strength(move: move, kg: kg, reps: reps, bodyweightKg: bodyweightKg)
        let level = Formulas.moveLevel(move: move, ratio: found.ratio, sex: sex)
        let needed = kgToNextLevel(
            move: move, level: level, estimatedKg: found.estimatedKg, bodyweightKg: bodyweightKg,
            sex: sex
        )
        let count = countToNextLevel(
            move: move, target: nextThreshold(move: move, level: level, sex: sex), kg: kg,
            reps: reps, bodyweightKg: bodyweightKg
        )
        return LiftPreview(
            estimatedOneRepMaxKg: found.estimatedKg, ratio: found.ratio, level: level,
            kgToNextLevel: needed, countToNextLevel: count,
            score: Formulas.moveScore(move: move, ratio: found.ratio, sex: sex)
        )
    }

    // MARK: 組裝

    /// 「大成」在 Tables.levelNames 裡的位置。
    private static let accomplishedLevel = 3
    private static let maximumKgToNext: Double = 9999
    private static let monthPrefixLength = 7

    /// 這個月有記錄的日子有幾天。日期字串的前七個字（yyyy-MM）一樣就是同一個月。
    static func monthCount(lifts: [LiftEntry], today: String) -> Int {
        let month = today.prefix(monthPrefixLength)
        return Set(lifts.map(\.date).filter { $0.prefix(monthPrefixLength) == month }).count
    }

    /// earliestDate 是第一次量測的日子；日期壞掉時 daysBetween 會丟 invalidDate。
    private static func point(
        of measurement: MeasurementEntry, heightCm: Double, since earliestDate: String
    ) throws -> FFMIPoint {
        let leanMassKg = Formulas.leanOf(measurement)
        let dayOffset = try Formulas.daysBetween(earliestDate, measurement.date)
        return FFMIPoint(
            date: measurement.date,
            ffmi: Formulas.ffmi(leanMassKg: leanMassKg, heightCm: heightCm),
            dayOffset: dayOffset
        )
    }

    /// 一筆修煉、一筆量測都沒有（走不出任何突破紀錄）回 nil。
    private static func realm(_ history: CultivationHistory) -> RealmDigest? {
        guard !history.breakthroughs.isEmpty else { return nil }
        let points = history.cultivation.total
        let standing = Formulas.realmOf(points: points)
        return RealmDigest(
            standing: standing, cultivation: history.cultivation,
            gap: Formulas.nextStageGap(points: points),
            stagePercent: Formulas.stageProgressPercent(points: points, standing: standing)
        )
    }

    /// sorted 照日期排好。還沒量過回 nil。
    private static func body(
        _ sorted: [MeasurementEntry], heightCm: Double, sex: Sex
    ) -> BodyDigest? {
        guard let measurement = sorted.last else { return nil }
        let leanMassKg = Formulas.leanOf(measurement)
        return BodyDigest(
            measurement: measurement, leanMassKg: leanMassKg,
            ffmi: Formulas.ffmi(leanMassKg: leanMassKg, heightCm: heightCm),
            gate: Formulas.bodyFatGate(bodyFatPercent: measurement.bodyFatPercent, sex: sex)
        )
    }

    private static func card(
        of move: Move, lifts: [LiftEntry], measurements: MeasurementsByDate, sex: Sex?
    ) -> MoveCard {
        let own = lifts.filter { $0.move == move.key }
        let calcs = own.compactMap { Formulas.liftCalc($0, byDate: measurements) }
        let ordered = calcs.sorted { left, right in
            (left.lift.date, left.lift.createdAtMs) < (right.lift.date, right.lift.createdAtMs)
        }
        var best: LiftCalc?
        for calc in calcs {
            if let current = best, !(calc.ratio > current.ratio) { continue }
            best = calc
        }
        var level = 0
        var needed: Int?
        var count: Int?
        var score = 0.0
        if let best, let sex {
            level = Formulas.moveLevel(move: move, ratio: best.ratio, sex: sex)
            score = Formulas.moveScore(move: move, ratio: best.ratio, sex: sex)
            needed = kgToNextLevel(
                move: move, level: level, estimatedKg: best.estimatedOneRepMaxKg,
                bodyweightKg: best.bodyweightKg, sex: sex
            )
            count = countToNextLevel(
                move: move, target: nextThreshold(move: move, level: level, sex: sex),
                kg: best.lift.kg, reps: best.lift.reps, bodyweightKg: best.bodyweightKg
            )
        }
        // 居家功法的走勢畫次數（棒式是秒數），槓鈴功法畫估計 1RM。
        let history = ordered.map { calc in
            move.unit == .load ? calc.estimatedOneRepMaxKg : Double(calc.lift.reps)
        }
        return MoveCard(
            move: move, best: best, hasRecords: !own.isEmpty, level: level, kgToNextLevel: needed,
            countToNextLevel: count, history: history, score: score
        )
    }

    /// 居家功法下一階還要多做幾下（棒式幾秒）：從這一組的次數往上找，第一個比值過門檻的就是。
    /// 用 Formulas.strength 一下一下試，不另寫反推公式，跟算等級的是同一個算式。
    /// target 是下一階的門檻；已到化境是 nil。
    private static func countToNextLevel(
        move: Move, target: Double?, kg: Double, reps: Int, bodyweightKg: Double
    ) -> Int? {
        let range = move.countRange
        guard move.unit != .load, let target, reps < range.upperBound else { return nil }
        let reached = (reps...range.upperBound).first { candidate in
            Formulas.strength(
                move: move, kg: kg, reps: candidate, bodyweightKg: bodyweightKg
            ).ratio >= target
        }
        return reached.map { $0 - reps }
    }

    /// 下一階的門檻；已到化境回 nil。
    private static func nextThreshold(move: Move, level: Int, sex: Sex) -> Double? {
        let thresholds = move.thresholds(for: sex)
        return level < thresholds.count ? thresholds[level] : nil
    }

    private static func kgToNextLevel(
        move: Move, level: Int, estimatedKg: Double, bodyweightKg: Double, sex: Sex
    ) -> Int? {
        guard move.unit == .load else { return nil }
        let thresholds = move.thresholds(for: sex)
        guard level < thresholds.count else { return nil }
        let needed = (thresholds[level] * bodyweightKg - estimatedKg).rounded(.up)
        // 先在浮點數裡夾住再轉整數，離譜的重量才不會讓 Int 轉換當掉。
        return Int(max(1, min(needed, maximumKgToNext)))
    }
}
