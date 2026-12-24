import RencanCore

// 健康計算的說明與出處（2026-11-23 App Store 審查 1.4.1 要求）。
// 寫進來的數字都對過論文摘要或原文；沒有出處的就明說是 app 自己訂的，不掛不相干的論文。
// 論文標題照原文，審查員與使用者才對得上；連結寫死，不帶任何使用者的資料。

enum HealthSourcesText {
    static let title = "算法與資料來源"
    static let disclaimer =
        "這個 app 的數字和境界只拿來記錄和玩遊戲，不能用來診斷或治療，也不能代替醫師的建議。"
        + "要決定跟健康有關的事之前，或是有慢性病、懷孕、身體不舒服，請先問醫師。"
}

/// 一筆出處：標題、期刊與年份、連結。
struct HealthSource: Identifiable {
    let title: String
    let detail: String
    let address: String

    var id: String { address }
}

/// 一個主題：講什麼、依據哪幾筆。
struct HealthSourceTopic: Identifiable {
    let title: String
    let note: String
    let sources: [HealthSource]

    var id: String { title }
}

extension HealthSourceTopic {
    static let all = [ffmi, realm, bodyFat, scale, oneRepMax, gong]

    private static let heightSlope = Formulas.fmt(Tables.ffmiHeightCorrectionPerMeter, digits: 1)
    private static let heightBase = Formulas.fmt(Tables.ffmiReferenceHeightMeters, digits: 1)
    private static let repsDivisor = Formulas.fmt(Tables.epleyRepsDivisor, digits: 0)

    private static let ffmi = HealthSourceTopic(
        title: "FFMI（去脂體重指數）",
        note: "FFMI = 去脂體重（公斤）÷ 身高（公尺）²，再加 \(heightSlope) ×（\(heightBase) − 身高）。"
            + "去脂體重是體重扣掉脂肪，剩下肌肉、骨頭和水分。沒填的話用體重 ×（1 − 體脂率）算。"
            + "照身高調整的那個 \(heightSlope) 是從男運動員的研究來的，女生也用同一個數字。",
        sources: [.kouri]
    )

    private static let realm = HealthSourceTopic(
        title: "境界與修為",
        note: "境界看修為，修為是修煉天數、功法等級、體魄三樣加起來。"
            + "每一樣算多少、修為到多少是哪個境界，都是這個 app 自己訂的遊戲設定，在醫學上不代表什麼。"
            + "FFMI 只用在體魄那一樣：拿 \(Tables.realmAverageWindowDays) 天內"
            + "最近 \(Tables.realmAverageCount) 次量的去脂體重，平均起來算，"
            + "修為只算從以前到現在最高的、升上去不會掉，這些也是 app 訂的規則。"
            + "體魄看這個 FFMI 在跟你一樣是男生（或女生）、有在練的人裡大概排在哪裡，男女各用一張參考表，"
            + "排越前面給的越多。參考表是 app 自己大概訂的，沒有研究直接給這張表，訂的時候參考了三個研究："
            + "沒用類固醇的男運動員 FFMI 最高大約 25；"
            + "體重正常的成人，FFMI 的範圍最低是男 16.7、女 14.6；女大學運動員的範圍最高是 23.9。",
        sources: [.kouri, .kyle, .harty]
    )

    private static let bodyFat = HealthSourceTopic(
        title: "體脂率與根基",
        note: "體脂超過男 \(limit(.male))%、女 \(limit(.female))% 顯示根基不穩，那次量的不算進體魄。"
            + "這條線是 app 訂的遊戲規則。"
            + "參考的範圍有兩組：瑞士健康成人是男 13.4–21.7%、女 24.6–33.2%；"
            + "美國運動委員會（ACE）的一般人範圍是男 18–24%、女 25–31%。",
        sources: [.kyle, .ace]
    )

    private static let scale = HealthSourceTopic(
        title: "體脂計準不準、怎麼量",
        note: "體脂計是用很小的電流大概算出來的，喝水、吃東西、運動、換一台量，數字都會變。"
            + "所以每次最好都在早上、上完廁所、還沒吃東西的時候量，看一段時間怎麼變，不要只看一次。",
        sources: [.tinsley, .kasper, .espen]
    )

    private static let oneRepMax = HealthSourceTopic(
        title: "大概最重（1RM）",
        note: "1RM = 重量 ×（1 + 次數 ÷ \(repsDivisor)），叫 Epley 公式。這是大概算出來的數字，"
            + "不要直接拿來當下一次要挑戰的重量。研究建議用 10 下以內的組來算，次數越多越不準。",
        sources: [.backSquat, .reynolds]
    )

    private static let gong = HealthSourceTopic(
        title: "功法等級標準",
        note: "入門到化境的標準是 app 訂的遊戲設定。深蹲、硬舉、臥推、肩推、划船、引體向上"
            + "是這個 app 一開始就有的數字，不是從研究來的；另外六門是照 Strength Level 的"
            + "使用者紀錄算出來的。女生的標準另外訂，大多是男生的六到七成。"
            + "居家七門（伏地挺身、仰臥起坐、徒手深蹲、弓箭步、臀橋、超人式、棒式）"
            + "照 Strength Level 男女分開的徒手次數與棒式秒數。",
        sources: [.strengthLevel]
    )

    private static func limit(_ sex: Sex) -> String {
        Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
    }
}

extension HealthSource {
    fileprivate static let kouri = HealthSource(
        title: "Fat-free mass index in users and nonusers of anabolic-androgenic steroids",
        detail: "Kouri 等，Clin J Sport Med，1995",
        address: "https://pubmed.ncbi.nlm.nih.gov/7496846/"
    )
    fileprivate static let kyle = HealthSource(
        title: "Body composition interpretation: contributions of the fat-free mass index",
        detail: "Kyle 等，Nutrition，2003",
        address: "https://pubmed.ncbi.nlm.nih.gov/12831945/"
    )
    fileprivate static let harty = HealthSource(
        title: "Upper and lower thresholds of fat-free mass index in female collegiate athletes",
        detail: "Harty 等，J Sports Sci，2019",
        address: "https://pubmed.ncbi.nlm.nih.gov/31238804/"
    )
    fileprivate static let ace = HealthSource(
        title: "Body Fat Percentage: Charting Averages in Men and Women",
        detail: "American Council on Exercise 網站，2024",
        address: "https://www.acefitness.org/about-ace/press-room/in-the-news/8602/"
            + "body-fat-percentage-charting-averages-in-men-and-women-very-well-health/"
    )
    fileprivate static let tinsley = HealthSource(
        title: "Influence of Acute Water Ingestion and Prolonged Standing on Raw Bioimpedance",
        detail: "Tinsley 等，J Electr Bioimpedance，2022",
        address: "https://pmc.ncbi.nlm.nih.gov/articles/PMC9124033/"
    )
    fileprivate static let kasper = HealthSource(
        title: "Come Back Skinfolds, All Is Forgiven: A Narrative Review",
        detail: "Kasper 等，Nutrients，2021",
        address: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8065383/"
    )
    fileprivate static let espen = HealthSource(
        title: "Bioelectrical impedance analysis, part II: utilization in clinical practice",
        detail: "Kyle 等，Clin Nutr（ESPEN 指引），2004",
        address: "https://pubmed.ncbi.nlm.nih.gov/15556267/"
    )
    /// 這篇講的是用動作速度估 1RM，引言列出 Epley 公式與它的準確度。
    fileprivate static let backSquat = HealthSource(
        title: "Accuracy of Predicting One-Repetition Maximum from Submaximal Velocity",
        detail: "Macarilla 等，J Hum Kinet，2022（引言列出 Epley 公式）",
        address: "https://pmc.ncbi.nlm.nih.gov/articles/PMC9465738/"
    )
    fileprivate static let reynolds = HealthSource(
        title: "Prediction of one repetition maximum strength from multiple repetition testing",
        detail: "Reynolds 等，J Strength Cond Res，2006",
        address: "https://pubmed.ncbi.nlm.nih.gov/16937972/"
    )
    fileprivate static let strengthLevel = HealthSource(
        title: "Strength Standards",
        detail: "Strength Level 網站，使用者自行回報的紀錄",
        address: "https://strengthlevel.com/strength-standards"
    )
}
