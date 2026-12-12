import Foundation

// 成就的判定（2026-12-10）。全部從 Digest 已經有的紀錄推出來：
//   1. 每個要看的數字（AchievementMetric）只算一條「由早到晚、那天結束時累計到多少」的軌跡，
//      看同一個數字的好幾張成就共用那一條，只是門檻不同；每條軌跡只把紀錄走一遍，不是每張重跑。
//   2. 拿到那天是軌跡上第一次到門檻的那一天，所以不用另外存，匯入匯出、刪紀錄都自動一致。
//   3. 境界與宗門直接用 Digest 的突破紀錄（Cultivation.swift 那一趟走出來的），不重算修為。
//   4. 半夜那張要知道「幾點記的」，只有它用到建立時間與時區；其他全看日期字串。
// Digest 建得起來就代表每個日期都是正確的 yyyy-MM-dd，所以這裡直接用字串排先後。
// 刪了紀錄，推不出來的成就就會不見：成就只反映紀錄本身，這是刻意的。
// 體魄、境界與宗門的軌跡在 AchievementTracks.swift（SwiftLint 一個檔最多 400 行）。

/// 軌跡上的一點：那天結束時累計到多少。
struct AchievementTrackPoint: Equatable {
    let date: String
    let value: Double
}

/// 一個數字由早到晚的軌跡。數字只會往上走（累計、歷來最高）。
struct AchievementTrack {
    let points: [AchievementTrackPoint]
    /// 沒拿到時進度環畫幾成，傳進門檻。預設是最後一點除以門檻。
    let progress: (Double) -> Double

    init(points: [AchievementTrackPoint], progress: ((Double) -> Double)? = nil) {
        self.points = points
        let latest = points.last?.value ?? 0
        self.progress = progress ?? { goal in AchievementTrack.fraction(latest, of: goal) }
    }

    /// 只有一點的軌跡：某件事第一次發生在 date；沒發生過是空的。
    init(firstOn date: String?) {
        let points = date.map { [AchievementTrackPoint(date: $0, value: 1)] } ?? []
        self.init(points: points)
    }

    /// 第一次到門檻那天；還沒到是 nil。
    func earnedOn(goal: Double) -> String? {
        points.first { $0.value >= goal }?.date
    }

    /// value 是 goal 的幾成，夾在 0 到 1。
    static func fraction(_ value: Double, of goal: Double) -> Double {
        guard goal > 0, value.isFinite else { return 0 }
        return max(0, min(1, value / goal))
    }
}

public enum AchievementJudge {
    /// 半夜那張：建立時間落在當地 0 點（含）到 4 點（不含）之間。
    static let midnightEndHour = 4
    private static let millisecondsPerSecond = 1000
    private static let secondsPerHour = 3600
    private static let secondsPerDay = 86_400

    /// 全部成就現在的樣子。digest 是畫面用的那一份；timeZone 只拿來看半夜那張是幾點記的。
    /// 日期壞掉時丟 RencanError.invalidDate（Digest 建得起來就不會）。
    public static func report(for digest: Digest, timeZone: TimeZone) throws -> AchievementReport {
        let trackByMetric = try tracks(for: digest, timeZone: timeZone)
        let statuses = AchievementCatalog.all.map { achievement in
            status(of: achievement, track: trackByMetric[achievement.metric])
        }
        return AchievementReport(statuses: statuses)
    }

    static func status(of achievement: Achievement, track: AchievementTrack?) -> AchievementStatus {
        if let earnedOn = track?.earnedOn(goal: achievement.goal) {
            return AchievementStatus(achievement: achievement, earnedOn: earnedOn, progress: 1)
        }
        // 秘密的沒拿到不透露走了幾成。
        guard let track, !achievement.isSecret else {
            return AchievementStatus(achievement: achievement, earnedOn: nil, progress: 0)
        }
        return AchievementStatus(
            achievement: achievement, earnedOn: nil, progress: track.progress(achievement.goal)
        )
    }

    /// 每個數字一條軌跡。修煉照日期、同一天照建立時間排一次，大家共用。
    static func tracks(
        for digest: Digest, timeZone: TimeZone
    ) throws -> [AchievementMetric: AchievementTrack] {
        let ordered = digest.lifts.sorted { left, right in
            (left.date, left.createdAtMs) < (right.date, right.createdAtMs)
        }
        let days = Set(digest.lifts.map(\.date)).sorted()
        // 各類的數字不重複，合併時不會有兩條撞在一起。
        var tracks = try trainingTracks(ordered: ordered, days: days)
        let physique = try physiqueTracks(digest: digest)
        tracks.merge(moveTracks(ordered: ordered, digest: digest)) { kept, _ in kept }
        tracks.merge(physique) { kept, _ in kept }
        tracks.merge(realmTracks(days: days, digest: digest)) { kept, _ in kept }
        tracks.merge(secretTracks(ordered: ordered, timeZone: timeZone)) { kept, _ in kept }
        return tracks
    }

    // MARK: 修煉

    private static func trainingTracks(
        ordered: [LiftEntry], days: [String]
    ) throws -> [AchievementMetric: AchievementTrack] {
        var dayPoints: [AchievementTrackPoint] = []
        for (index, day) in days.enumerated() {
            dayPoints.append(AchievementTrackPoint(date: day, value: Double(index + 1)))
        }
        var liftedKg = 0.0
        var kgPoints: [AchievementTrackPoint] = []
        for lift in ordered {
            liftedKg += lift.kg * Double(lift.reps) * Double(lift.sets)
            kgPoints.append(AchievementTrackPoint(date: lift.date, value: liftedKg))
        }
        let returnDay = try firstReturnDay(days)
        var tracks: [AchievementMetric: AchievementTrack] = [:]
        tracks[.trainDays] = AchievementTrack(points: dayPoints)
        tracks[.liftedKg] = AchievementTrack(points: kgPoints)
        tracks[.returned] = AchievementTrack(firstOn: returnDay)
        return tracks
    }

    /// 第一次「離上一個修煉日滿 21 天（含）」的那個修煉日；出關的天數跟慶祝用同一個數字。
    private static func firstReturnDay(_ days: [String]) throws -> String? {
        var previousNumber: Int?
        for day in days {
            let number = try Formulas.dayNumber(of: day)
            if let previousNumber, number - previousNumber >= Tables.returnGapDays {
                return day
            }
            previousNumber = number
        }
        return nil
    }

    // MARK: 功法

    /// 功法等級跟 Digest 的功法卡同一個算法（liftCalc 找那天的體重）；沒選性別就沒有等級。
    /// 只看要器材的十二門（MoveGroup.gymRows）：2026-12-12 加居家時多米說成就先不動。
    private static func moveTracks(
        ordered allLifts: [LiftEntry], digest: Digest
    ) -> [AchievementMetric: AchievementTrack] {
        let gymKeys = Set(Tables.gymMoves.map(\.key))
        let ordered = allLifts.filter { gymKeys.contains($0.move) }
        let measurements = MeasurementsByDate(digest.measurements)
        var practiced: Set<MoveKey> = []
        var enteredGroups: Set<MoveGroup> = []
        var bestLevel = 0
        var movePoints: [AchievementTrackPoint] = []
        var levelPoints: [AchievementTrackPoint] = []
        var groupPoints: [AchievementTrackPoint] = []
        for lift in ordered {
            practiced.insert(lift.move)
            let moveCount = Double(practiced.count)
            movePoints.append(AchievementTrackPoint(date: lift.date, value: moveCount))
            guard let sex = digest.sex else { continue }
            guard let calc = Formulas.liftCalc(lift, byDate: measurements) else { continue }
            let level = Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: sex)
            bestLevel = max(bestLevel, level)
            if level > 0 { enteredGroups.insert(calc.move.group) }
            levelPoints.append(AchievementTrackPoint(date: lift.date, value: Double(bestLevel)))
            groupPoints.append(
                AchievementTrackPoint(date: lift.date, value: Double(enteredGroups.count))
            )
        }
        // 沒拿到時的進度看雷達圖的分數（有小數，看得出快到下一階），比只看等級一格一格跳順。
        let gymCards = digest.moveCards.filter { gymKeys.contains($0.move.key) }
        let bestScore = gymCards.map(\.score).max() ?? 0
        let levelTrack = AchievementTrack(points: levelPoints) { goal in
            AchievementTrack.fraction(bestScore, of: goal)
        }
        var tracks: [AchievementMetric: AchievementTrack] = [:]
        tracks[.distinctMoves] = AchievementTrack(points: movePoints)
        tracks[.bestMoveLevel] = levelTrack
        tracks[.coveredGroups] = AchievementTrack(points: groupPoints)
        return tracks
    }

    // MARK: 秘密

    private static func secretTracks(
        ordered: [LiftEntry], timeZone: TimeZone
    ) -> [AchievementMetric: AchievementTrack] {
        let midnight = ordered.first { lift in
            guard let hour = localHour(ofMilliseconds: lift.createdAtMs, in: timeZone) else {
                return false
            }
            return hour < midnightEndHour
        }
        let newYearsEve = ordered.first { AchievementCatalog.newYearsEves.contains($0.date) }
        let leapDay = ordered.first { $0.date.hasSuffix("-02-29") }
        var tracks: [AchievementMetric: AchievementTrack] = [:]
        tracks[.midnightLift] = AchievementTrack(firstOn: midnight?.date)
        tracks[.newYearsEveLift] = AchievementTrack(firstOn: newYearsEve?.date)
        tracks[.leapDayLift] = AchievementTrack(firstOn: leapDay?.date)
        return tracks
    }

    /// 建立時間在當地是幾點（0 到 23）。建立時間是 0 或負的（舊資料、沒帶時間）回 nil，
    /// 不然 1970-01-01 的 0 點會被當成半夜記的。
    static func localHour(ofMilliseconds milliseconds: Int, in timeZone: TimeZone) -> Int? {
        guard milliseconds > 0 else { return nil }
        let seconds = milliseconds / millisecondsPerSecond
        let instant = Date(timeIntervalSince1970: Double(seconds))
        let localSeconds = seconds + timeZone.secondsFromGMT(for: instant)
        let secondOfDay = (localSeconds % secondsPerDay + secondsPerDay) % secondsPerDay
        return secondOfDay / secondsPerHour
    }
}
