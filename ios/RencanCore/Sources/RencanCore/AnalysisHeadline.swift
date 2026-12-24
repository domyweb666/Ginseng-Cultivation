import Foundation

// 分析頁第一層四張結論卡上的字（2026-12-23 介面重排，多米定案：第一層只放四張卡、一張一句結論，
// 圖表與清單收到第二層）。句子要看資料才寫得出來，所以判斷住在這裡，畫面只排版（規矩檔第 1 節）。
// 每一句都只講 Digest 裡查得到的事；等級名、境界期別都從 Tables 拿，不另外取名。
//
// 功法：
//   沒練過 →「還沒練過任何一門」，小字「看 19 門功法有哪些」。
//   練過 →「練過 N 門，最高到〈等級〉」；練過的都還沒過入門 →「練過 N 門，還沒到入門」。
//   有紀錄但沒量過體重，等級算不出來 → 只寫「練過 N 門」，小字「先量一次體重，才算得出等級」。
//   小字：還有沒練過的 →「還有 N 門沒練過」；每一門都練過 →「有 N 門還在〈最低那一階〉」，
//   每一門都到最高一階 →「每一門都到化境」。
// 境界：
//   還沒有境界 →「還沒有境界」。有 →「〈境界期別〉，往〈下一期〉走了 P%」（P 跟境界碑上的是同一個數）；
//   已是最後一期 →「〈境界期別〉，已經是最高一期」。
//   小字寫第二層有哪幾塊；沒量過體組成就沒有走勢圖，那時不寫「走勢」。
// 修煉天數：
//   沒練過 →「還沒開始修煉」。這週練過 →「這週 N 天，累計 M 天」；
//   這週還沒練、以前練過 → 只寫「累計 M 天」，不寫「這週 0 天」（2026-11-25 多米定）。
// 成就：
//   一張都沒拿到 →「還沒拿到成就」。拿到 →「拿到 N 張」，有還沒點開看過的 →「拿到 N 張，有 K 張新的」。

/// 一張結論卡上的兩行字。
public struct CardHeadline: Equatable {
    /// 粗體那一句結論
    public let conclusion: String
    /// 底下那行灰色小字
    public let detail: String
}

/// 功法、境界、修煉天數三張卡的字，加上修煉天數卡右邊那排點。
/// 成就那張要看「點開看過了沒」，那是 app 自己記的事，所以另外一個函式只吃兩個數字。
public struct AnalysisHeadline: Equatable {
    public let gong: CardHeadline
    public let realm: CardHeadline
    public let days: CardHeadline
    /// 這一週週一到週日哪幾天練過，共七格。
    public let weekMarks: [Bool]

    /// 日期壞掉時丟 RencanError.invalidDate。Digest 建得出來日期就是好的，這裡照樣往上丟、不吞。
    public init(digest: Digest) throws {
        gong = AnalysisHeadline.gong(digest.moveCards)
        realm = AnalysisHeadline.realm(digest.realm, hasTrend: !digest.ffmiHistory.isEmpty)
        days = AnalysisHeadline.days(weekCount: digest.weekCount, trainDays: digest.trainDays)
        weekMarks = try AnalysisHeadline.weekMarks(
            days: digest.lifts.map(\.date), today: digest.today
        )
    }

    /// earnedCount 是拿到幾張，newCount 是其中還沒點開看過的有幾張。
    public static func achievements(earnedCount: Int, newCount: Int) -> CardHeadline {
        let detail = "看所有成就"
        guard earnedCount >= 1 else {
            return CardHeadline(conclusion: "還沒拿到成就", detail: detail)
        }
        let lead = "拿到 \(earnedCount) 張"
        let conclusion = newCount >= 1 ? lead + "，有 \(newCount) 張新的" : lead
        return CardHeadline(conclusion: conclusion, detail: detail)
    }

    // MARK: 各張卡

    /// 「入門」在 Tables.levelNames 裡的位置；0 是未入門。
    private static let firstLevel = 1
    private static let daysPerWeek = 7
    /// 1970-01-01 是週四，離那一週的週一 3 天（跟 Formulas.daysThisWeek 用的是同一個數）。
    private static let epochToMondayShift = 3

    static func gong(_ cards: [MoveCard]) -> CardHeadline {
        let trained = cards.filter(\.hasRecords)
        guard !trained.isEmpty else {
            return CardHeadline(
                conclusion: "還沒練過任何一門", detail: "看 \(cards.count) 門功法有哪些"
            )
        }
        let lead = "練過 \(trained.count) 門"
        // 有紀錄但每一門都沒有比值：還沒量過體重，等級是算不出來，不是未入門，所以不講等級。
        guard trained.contains(where: { $0.best != nil }) else {
            return CardHeadline(conclusion: lead, detail: "先量一次體重，才算得出等級")
        }
        let topLevel = trained.map(\.level).max() ?? 0
        let hasReached = topLevel >= firstLevel
        let reach = hasReached ? "，最高到" : "，還沒到"
        let levelName = Tables.levelNames[hasReached ? topLevel : firstLevel]
        return CardHeadline(
            conclusion: lead + reach + levelName,
            detail: gongDetail(cards, trainedCount: trained.count)
        )
    }

    /// 功法卡的小字：先講還有幾門沒練過；每一門都練過了才講最低那一階還有幾門。
    private static func gongDetail(_ cards: [MoveCard], trainedCount: Int) -> String {
        let untrainedCount = cards.count - trainedCount
        if untrainedCount >= 1 {
            return "還有 \(untrainedCount) 門沒練過"
        }
        let lowestLevel = cards.map(\.level).min() ?? 0
        guard lowestLevel < Tables.levelNames.count - 1 else {
            return "每一門都到" + Tables.levelNames[lowestLevel]
        }
        let lowestCount = cards.filter { $0.level == lowestLevel }.count
        return "有 \(lowestCount) 門還在" + Tables.levelNames[lowestLevel]
    }

    /// hasTrend 是量過體組成、第二層畫得出走勢圖。
    static func realm(_ realm: RealmDigest?, hasTrend: Bool) -> CardHeadline {
        guard let realm else {
            return CardHeadline(conclusion: "還沒有境界", detail: "記一筆修煉或量一次體組成就有")
        }
        let detail = hasTrend ? "變化、突破紀錄、天梯" : "突破紀錄、天梯"
        let label = realm.standing.label
        guard let gap = realm.gap else {
            return CardHeadline(conclusion: label + "，已經是最高一期", detail: detail)
        }
        let percent = Formulas.fmt(realm.stagePercent, digits: 0)
        return CardHeadline(
            conclusion: "\(label)，往\(gap.nextLabel)走了 \(percent)%", detail: detail
        )
    }

    static func days(weekCount: Int, trainDays: Int) -> CardHeadline {
        guard trainDays >= 1 else {
            return CardHeadline(conclusion: "還沒開始修煉", detail: "練完按下面的加號記一筆")
        }
        let total = "累計 \(trainDays) 天"
        let conclusion = weekCount >= 1 ? "這週 \(weekCount) 天，" + total : total
        return CardHeadline(conclusion: conclusion, detail: "最近練了什麼")
    }

    /// 這一週七天各有沒有練：第 0 格是週一，第 6 格是週日。週一怎麼找跟 Formulas.daysThisWeek 一樣。
    /// days 可以重複（同一天記好幾筆）；不在這一週的日子不理。
    static func weekMarks(days: [String], today: String) throws -> [Bool] {
        let todayNumber = try Formulas.dayNumber(of: today)
        // 餘數再加 7 取一次，1970 年以前的日期（負的天數）也算得對。
        let remainder = (todayNumber + epochToMondayShift) % daysPerWeek
        let mondayNumber = todayNumber - (remainder + daysPerWeek) % daysPerWeek
        var marks = Array(repeating: false, count: daysPerWeek)
        for day in Set(days) {
            let offset = try Formulas.dayNumber(of: day) - mondayNumber
            if marks.indices.contains(offset) {
                marks[offset] = true
            }
        }
        return marks
    }
}
