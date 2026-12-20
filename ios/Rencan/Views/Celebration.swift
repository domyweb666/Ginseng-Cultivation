import Foundation
import RencanCore

/// 全螢幕慶祝要顯示的內容。判定（哪一種）由 RencanCore 的 Judgement 決定，
/// 這裡只把判定結果寫成畫面上的字，文案照網頁版 index.html 的 celebrate 呼叫與設計畫布 Celebrate。
struct Celebration: Identifiable, Equatable {
    let id = UUID()
    /// 最上面那行小字：踏入仙途、境界突破、大境界突破、宗門晉升、第一筆修煉、功法突破、回來修煉。
    let heading: String
    /// 立繪的資源名；記修煉的慶祝只有宗門晉升與境界突破有圖。
    /// 宗門晉升放使用者現在境界那張（2026-12-10 換成人蔘精，沒有長老圖了）。
    let portrait: String?
    /// 大字：境界名、宗門身分、等級名、引氣入體、精進、出關。
    let title: String
    /// 大字旁邊的小一號字：期別。
    let stage: String?
    /// 大字下面的說明，一行一句。
    let lines: [String]
    /// 粒子數，照網頁版各種慶祝的數量。
    let particleCount: Int

    static func == (lhs: Celebration, rhs: Celebration) -> Bool {
        lhs.id == rhs.id
    }
}

extension Celebration {
    /// 記一筆修煉之後要不要放煙火。功法精進、開練與修煉 +1 回 nil，改用小提示。
    /// 2026-12-09 境界改看修為，記修煉也會突破。
    /// 2026-12-20 手感層：平常的破紀錄（功法精進）不再放全螢幕，表單上槓鈴先彎、記下時小提示加重震；
    /// 隔了 21 天回來又破紀錄的那一筆照樣放「出關」，多寫一句破了紀錄。
    static func make(for judgement: LiftJudgement, move: Move) -> Celebration? {
        let moveText = "\(move.artName)・\(move.name)"
        let daysText = "累計修煉 \(judgement.trainDaysAfter) 天"
        // 不是出關時是空字串，畫面不佔位置。
        let returnText = judgement.isReturn ? "出關後的第一筆" : ""
        switch judgement.outcome {
        case .breakthrough, .majorBreakthrough:
            return breakthrough(judgement, move: move, note: returnText)
        case .sectPromotion:
            let extra = promotionText(judgement, move: move)
            return Celebration(
                heading: "宗門晉升",
                portrait: RencanPortrait.name(realmIndex: judgement.standing.realmIndex),
                title: judgement.sectAfter.title, stage: nil,
                lines: [daysText, extra, returnText], particleCount: 150
            )
        case .firstLift:
            return Celebration(
                heading: "第一筆修煉", portrait: nil, title: "引氣入體", stage: nil,
                lines: [moveText, daysText, firstLevelText(judgement.level)], particleCount: 120
            )
        case .levelUp:
            let strength = strengthText(judgement.calc, move: move)
            return Celebration(
                heading: "功法突破", portrait: nil,
                title: Tables.levelNames[judgement.level ?? 0], stage: nil,
                lines: [moveText, strength, returnText], particleCount: 130
            )
        case .personalBest:
            guard judgement.isReturn else { return nil }
            return Celebration(
                heading: "回來修煉", portrait: nil, title: "出關", stage: nil,
                lines: [daysText, moveText, "\(move.artName)也破了紀錄"], particleCount: 120
            )
        case .returned:
            return Celebration(
                heading: "回來修煉", portrait: nil, title: "出關", stage: nil,
                lines: [daysText, moveText], particleCount: 120
            )
        case .firstRecord, .logged:
            return nil
        }
    }

    /// 記修煉讓境界突破：跟量體組成的境界突破同一種畫面（立繪、境界名、期別），內容用存完之後的境界。
    /// 同一筆也讓功法突破就順便提一句；note 是出關後第一筆的那一句，不是出關時是空字串。
    private static func breakthrough(
        _ judgement: LiftJudgement, move: Move, note: String
    ) -> Celebration {
        let standing = judgement.standing
        let isMajor = judgement.outcome == .majorBreakthrough
        let days = Formulas.durTxt(days: judgement.daysSincePrevious ?? 0)
        let levelUp = levelUpText(judgement, move: move)
        return Celebration(
            heading: isMajor ? "大境界突破" : "境界突破",
            portrait: RencanPortrait.name(realmIndex: standing.realmIndex),
            title: standing.realm.name, stage: Tables.stages[standing.stageIndex],
            lines: ["距上一階 " + days, standing.realm.summary, levelUp, note],
            particleCount: isMajor ? 240 : 140
        )
    }

    /// 記一筆修煉之後的小提示（功法精進、開練、修煉 +1）。
    static func toast(for judgement: LiftJudgement, move: Move) -> String {
        if judgement.outcome == .personalBest {
            return recordToast(judgement, move: move)
        }
        if judgement.outcome == .firstRecord, let level = judgement.level {
            return "\(move.artName)開練，目前\(Tables.levelNames[level])"
        }
        if judgement.calc == nil {
            return "已記下\(move.artName)，修煉 +1。量過體重才算得出等級"
        }
        return "已記下\(move.artName)，修煉 +1"
    }

    /// 量一次體組成之後要不要放煙火。根基不穩與結算回 nil，改用小提示。
    static func make(for judgement: MeasurementJudgement) -> Celebration? {
        let standing = judgement.standing
        // 境界看修為，不再把 FFMI 寫成突破的原因（2026-12-09）；FFMI 在表單預覽與分析頁看得到。
        var lines: [String] = []
        let heading: String
        let particleCount: Int
        switch judgement.outcome {
        case .enteredPath:
            heading = "踏入仙途"
            particleCount = 120
            lines.append("修煉從今天開始")
        case .breakthrough, .majorBreakthrough:
            let isMajor = judgement.outcome == .majorBreakthrough
            heading = isMajor ? "大境界突破" : "境界突破"
            particleCount = isMajor ? 240 : 140
            let days = Formulas.durTxt(days: judgement.daysSincePrevious ?? 0)
            lines.append("距上一階 " + days)
        case .unstable, .settled:
            return nil
        }
        lines.append(standing.realm.summary)
        if let title = judgement.promotedSectTitle {
            lines.append("宗門身分晉升為\(title)")
        }
        return Celebration(
            heading: heading,
            portrait: RencanPortrait.name(realmIndex: standing.realmIndex),
            title: standing.realm.name, stage: Tables.stages[standing.stageIndex], lines: lines,
            particleCount: particleCount
        )
    }

    /// 量一次體組成之後的小提示（根基不穩、結算）。
    static func toast(for judgement: MeasurementJudgement, sex: Sex) -> String {
        let label = judgement.standing.label
        guard judgement.outcome == .unstable else { return "境界結算：" + label }
        let limit = Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
        return "境界結算：\(label)（體脂超過 \(limit)%，這次不算進體魄）"
    }

    /// 宗門晉升的第二行：同一筆也突破或破紀錄就講那個，沒有就是新身分的說明。
    private static func promotionText(_ judgement: LiftJudgement, move: Move) -> String {
        let levelUp = levelUpText(judgement, move: move)
        guard levelUp.isEmpty else { return levelUp }
        guard judgement.gainKg == nil else { return "\(move.artName)也破了紀錄" }
        return judgement.sectAfter.note
    }

    /// 同一筆也讓功法升了一階時順便提的那一句；沒有就是空字串，畫面不佔位置。
    private static func levelUpText(_ judgement: LiftJudgement, move: Move) -> String {
        guard judgement.isLevelUp, let level = judgement.level else { return "" }
        return "\(move.artName)也同時突破至\(Tables.levelNames[level])"
    }

    /// 引氣入體的最後一行。
    private static func firstLevelText(_ level: Int?) -> String {
        guard let level else { return "量過體重才算得出等級" }
        return "目前\(Tables.levelNames[level])"
    }

    /// 功法精進的小提示：哪一門破了紀錄、比歷來最高多幾公斤。
    /// 自重與居家功法的「多幾公斤」是換算出來的數字，講了沒人看得懂，只寫新紀錄。
    private static func recordToast(_ judgement: LiftJudgement, move: Move) -> String {
        let title = "\(move.artName)新紀錄"
        guard move.unit == .load, !move.usesBodyweight, let gainKg = judgement.gainKg else {
            return title
        }
        return title + "，估計 1RM 比歷來最高多 \(Formulas.fmt(gainKg, digits: 1)) 公斤"
    }

    /// 居家功法（2026-12-12）沒有公斤可講，講這一組做了幾下、撐了幾秒。
    private static func strengthText(_ calc: LiftCalc?, move: Move) -> String {
        guard let calc else { return "" }
        switch move.unit {
        case .reps:
            return "一組 \(calc.lift.reps) 下"
        case .seconds:
            return "撐了 \(calc.lift.reps) 秒"
        case .load:
            break
        }
        let ratio = Formulas.fmt(calc.ratio, digits: 2)
        if move.usesBodyweight {
            return "相當於 \(ratio) 倍體重的拉力"
        }
        let oneRepMax = Formulas.fmt(calc.estimatedOneRepMaxKg, digits: 0)
        return "估計 1RM \(oneRepMax) 公斤，\(ratio) 倍體重"
    }
}
