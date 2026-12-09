import Foundation

// 成就判定的另一半：體魄、境界與宗門的軌跡。
// 從 AchievementJudge.swift 拆出來只因為 SwiftLint 一個檔最多 400 行；它仍是 AchievementJudge 的一部分。

extension AchievementJudge {
    // MARK: 體魄

    /// 量測照日期排一次（同一天照建立時間），四條軌跡共用。
    static func physiqueTracks(digest: Digest) throws -> [AchievementMetric: AchievementTrack] {
        let sorted = Formulas.byDate(digest.measurements)
        var countPoints: [AchievementTrackPoint] = []
        for (index, measurement) in sorted.enumerated() {
            let count = Double(index + 1)
            countPoints.append(AchievementTrackPoint(date: measurement.date, value: count))
        }
        // 體脂門檻男女不同，沒選性別就不知道穩不穩。
        let firstStable = digest.sex.flatMap { sex in
            sorted.first { Formulas.isWithinBodyFatLimit($0, sex: sex) }
        }
        let highs = try physiqueHighPoints(sorted, heightCm: digest.heightCm, sex: digest.sex)
        let span = try spanPoints(sorted)
        var tracks: [AchievementMetric: AchievementTrack] = [:]
        tracks[.measurementCount] = AchievementTrack(points: countPoints)
        tracks[.stableBodyFat] = AchievementTrack(firstOn: firstStable?.date)
        tracks[.physiqueHighs] = AchievementTrack(points: highs)
        tracks[.measuringSpanDays] = AchievementTrack(points: span)
        return tracks
    }

    /// FFMI 創新高：體脂在門檻以內的量測，各自的「近三次平均」FFMI（跟修為的體魄同一個平均，
    /// RealmAverage.swift）比之前每一次都高就算一次。第一次量的沒有可比的，不算。
    /// 沒填身高、沒選性別就算不出 FFMI，沒有這條。
    private static func physiqueHighPoints(
        _ sorted: [MeasurementEntry], heightCm: Double?, sex: Sex?
    ) throws -> [AchievementTrackPoint] {
        guard let heightCm, let sex else { return [] }
        let stable = sorted.filter { Formulas.isWithinBodyFatLimit($0, sex: sex) }
        var bestFFMI: Double?
        var highCount = 0
        var points: [AchievementTrackPoint] = []
        for (index, measurement) in stable.enumerated() {
            let average = try Formulas.leanAverage(of: measurement, earlier: stable[..<index])
            let ffmi = Formulas.ffmi(leanMassKg: average.leanMassKg, heightCm: heightCm)
            if let bestFFMI, ffmi > bestFFMI { highCount += 1 }
            bestFFMI = max(bestFFMI ?? ffmi, ffmi)
            points.append(AchievementTrackPoint(date: measurement.date, value: Double(highCount)))
        }
        return points
    }

    /// 每一次量測離第一次量隔了幾天。
    private static func spanPoints(_ sorted: [MeasurementEntry]) throws -> [AchievementTrackPoint] {
        guard let first = sorted.first else { return [] }
        let firstNumber = try Formulas.dayNumber(of: first.date)
        var points: [AchievementTrackPoint] = []
        for measurement in sorted {
            let days = try Formulas.dayNumber(of: measurement.date) - firstNumber
            points.append(AchievementTrackPoint(date: measurement.date, value: Double(days)))
        }
        return points
    }

    // MARK: 境界與宗門

    /// 境界直接用 Digest 的突破紀錄：它只在到了更高一期時記一筆，所以期別序號只會往上。
    /// 宗門身分照日期把修煉天數與到過的最高大境界一起往前推，每天問一次 sectOf。
    static func realmTracks(
        days: [String], digest: Digest
    ) -> [AchievementMetric: AchievementTrack] {
        let cultivationPoints = digest.realm?.cultivation.total ?? 0
        var stagePoints: [AchievementTrackPoint] = []
        for breakthrough in digest.breakthroughs {
            let rank = Double(breakthrough.stageRank)
            stagePoints.append(AchievementTrackPoint(date: breakthrough.date, value: rank))
        }
        let stageTrack = AchievementTrack(points: stagePoints) { goal in
            AchievementJudge.stageProgress(points: cultivationPoints, stageRank: Int(goal))
        }
        let sectPoints = sectRankPoints(days: days, breakthroughs: digest.breakthroughs)
        let trainDays = days.count
        let sectTrack = AchievementTrack(points: sectPoints) { goal in
            AchievementJudge.sectProgress(
                trainDays: trainDays, points: cultivationPoints, rankIndex: Int(goal)
            )
        }
        var tracks: [AchievementMetric: AchievementTrack] = [:]
        tracks[.stageRank] = stageTrack
        tracks[.sectRank] = sectTrack
        return tracks
    }

    /// 修為走到那一期門檻的幾成。
    private static func stageProgress(points: Int, stageRank: Int) -> Double {
        guard Tables.stageThresholds.indices.contains(stageRank) else { return 0 }
        let threshold = Double(Tables.stageThresholds[stageRank])
        return AchievementTrack.fraction(Double(points), of: threshold)
    }

    /// 宗門那一階要天數也要境界，兩邊各走了幾成，取比較少的那邊。
    private static func sectProgress(trainDays: Int, points: Int, rankIndex: Int) -> Double {
        guard Tables.ranks.indices.contains(rankIndex) else { return 0 }
        let rank = Tables.ranks[rankIndex]
        let dayPart = AchievementTrack.fraction(Double(trainDays), of: Double(rank.requiredDays))
        guard rank.requiredRealmIndex >= 0 else { return dayPart }
        let realmStart = rank.requiredRealmIndex * Tables.stages.count
        return min(dayPart, stageProgress(points: points, stageRank: realmStart))
    }

    /// 修煉日與突破日合在一起由早到晚走：修煉天數與到過的最高大境界都只會往上，
    /// 所以宗門身分也只會往上（客卿那種看的也是同一階的位置）。
    private static func sectRankPoints(
        days: [String], breakthroughs: [Breakthrough]
    ) -> [AchievementTrackPoint] {
        let trainDaySet = Set(days)
        let dates = trainDaySet.union(breakthroughs.map(\.date)).sorted()
        // 同一天的突破只看到哪個大境界。
        let realmByDate = Dictionary(
            breakthroughs.map { ($0.date, $0.stageRank / Tables.stages.count) },
            uniquingKeysWith: { first, second in max(first, second) }
        )
        var trainDayCount = 0
        var realmIndex = Tables.noRealmIndex
        var points: [AchievementTrackPoint] = []
        for date in dates {
            if trainDaySet.contains(date) { trainDayCount += 1 }
            if let reached = realmByDate[date] { realmIndex = max(realmIndex, reached) }
            let status = Formulas.sectOf(trainDays: trainDayCount, realmIndex: realmIndex)
            points.append(AchievementTrackPoint(date: date, value: Double(status.rankIndex)))
        }
        return points
    }
}
