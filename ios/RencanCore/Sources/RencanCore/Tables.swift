import Foundation

// 跟網頁版 index.html L203–230 一字不改的表：STAGES、MOVES、LV，還有 RANKS 的名字與天數。
// 例外：FFMI 身高校正（2026-11-23 兩邊一起從 6.1 改 6.3）。
// 境界 2026-12-09 改修為制（規則在 .vibe/修為制規則.md），REALMS 不再照網頁版：
// 六境是築基、金丹、元嬰、化神、渡劫、飛升，煉氣、大乘拿掉；門檻是修為（stageThresholds），不是 FFMI。
// RANKS 的境界門檻照名字對到新的六境：真傳弟子要金丹、長老要元嬰、太上長老要化神，
// 內門以下不看境界（網頁版內門要築基）。後三階的說明句跟著境界名改。
//
// 網頁版縮寫對照（規矩檔第 3 節：搬過來一律改成完整名）：
//   REALMS：n → name、d → summary
//   MOVES：k → key、n → name、f → artName、th → thresholds、bw → usesBodyweight
//   RANKS：n → name、d → requiredDays、r → requiredRealmIndex、t → note
//   其他：bf → bodyFatPercent、lean → leanMassKg、hcm → heightCm、f → ffmi、bw → bodyweightKg

/// 大境界。要多少修為才到，在 Tables.stageThresholds。
public struct Realm: Equatable {
    public let name: String
    /// 修仙味的一句，突破慶祝畫面用。
    public let summary: String
    /// 白話的一句，分析頁天梯用（2026-12-13 多米說天梯的數字看不懂，要寫「還是小菜雞」這種描述）。
    public let plainNote: String
}

/// 功法的代號，存檔與匯出入的 move 欄位用這個字。前六個跟網頁版同字；
/// 中間六個是 2026-11-18 擴成十二門時加的，最後七個是 2026-12-12 加的第四排「居家」
/// （網頁版已停用，這十三個只有 app 認得，跟網頁版無關）。
public enum MoveKey: String, CaseIterable {
    case squat
    case dead
    case bench
    case ohp
    case row
    case pull
    case frontSquat
    case romanianDeadlift
    case hipThrust
    case inclineBench
    case dip
    case curl
    case pushUp
    case sitUp
    case airSquat
    case lunge
    case gluteBridge
    case superman
    case plank
}

/// 功法分四排：腿、推、拉（2026-11-18 擴成十二門時多米定的），加上居家（2026-12-12 多米定的，
/// 在家不用器材的七門），記一筆表單一排一組。
public enum MoveGroup: String, CaseIterable {
    case legs = "腿"
    case push = "推"
    case pull = "拉"
    case home = "居家"

    /// 要器材的三排。成就「三才」「涉獵六門」「博採眾長」只看這三排（2026-12-12：
    /// 多米說成就先不動，居家加進來之前拿到的成就不能因此變難或變簡單）。
    public static let gymRows: [MoveGroup] = [.legs, .push, .pull]
}

/// 一門功法的紀錄怎麼看。存檔的欄位不變（kg、reps），只是 reps 這一格的意思跟算等級的方法不同。
public enum MoveUnit: Equatable {
    /// 槓上的重量加次數，換成估計 1RM（原本十二門）。
    case load
    /// 居家：只看一組做幾下，換算方法跟雙槓撐體一樣（體重 ×（1 + 次數 ÷ 30）÷ 體重）。
    case reps
    /// 棒式：reps 那一格存的是撐了幾秒，直接拿秒數比門檻。
    case seconds
}

/// 一門功法：動作名、功法名、五階門檻（估計 1RM ÷ 體重）。
public struct Move: Equatable {
    public let key: MoveKey
    public let name: String
    public let artName: String
    public let thresholds: [Double]
    /// 女性的五階門檻（.vibe/女性版規則.md 第三節）。thresholds 是網頁版原本的男性門檻，不動。
    public let femaleThresholds: [Double]
    /// 引體向上、雙槓撐體這種要把自身體重算進負重的動作。
    public let usesBodyweight: Bool
    public let group: MoveGroup
    /// 紀錄怎麼看：槓鈴重量、居家次數、棒式秒數（2026-12-12 加居家時加的，唯一新欄位）。
    public let unit: MoveUnit

    /// 次數（棒式是秒數）的合理範圍，表單、Siri、匯入都用這個（Validation）。
    public var countRange: ClosedRange<Int> {
        switch unit {
        case .load:
            return Tables.repsRange
        case .reps:
            return Tables.homeRepsRange
        case .seconds:
            return Tables.holdSecondsRange
        }
    }
}

/// 宗門身分的一階：要幾天修煉、要到哪個大境界。
public struct Rank: Equatable {
    public let name: String
    public let requiredDays: Int
    /// 要求的大境界序號；-1 代表不看境界。
    public let requiredRealmIndex: Int
    public let note: String
}

/// 體魄參考表的一點：FFMI 到了 ffmi，就贏過 share（0 到 1）的有在練的同性別的人。
public struct PhysiqueReferencePoint: Equatable {
    public let ffmi: Double
    public let share: Double
}

public enum Tables {
    /// 體脂率門檻（%）：高於這個值顯示「根基不穩」，那一次量測不算進體魄（修為制規則第三節）。
    public static let bodyFatStableThresholdPercent: Double = 20

    /// 女性的體脂率門檻（%）。依據 ACE 體脂分級，男性 20% 對過去是 27%（女性版規則第二節）。
    public static let femaleBodyFatStableThresholdPercent: Double = 27
    /// 體脂離門檻不到 2 個百分點算「根基浮動」（網頁版的 18）。
    public static let bodyFatWaveringBandPercent: Double = 2
    /// 道行：有記修煉的日子，一天幾點修為。
    public static let pointsPerTrainDay: Int = 10
    /// 功法：一門功法到某一階值幾點修為，位置是功法等級 0–5（未入門到化境）。
    public static let moveLevelPoints: [Int] = [0, 50, 150, 300, 500, 750]
    /// 體魄（第三代，2026-12-10 多米定）：FFMI 先查同性別的參考表得到「贏過幾成有在練的人」（share），
    /// 體魄 = 1000 ×（−ln(1 − share)），越往前每一格給越多。中位數約 690、前 10% 約 2300、前 1% 約 4600。
    public static let physiquePointsScale: Double = 1000
    /// share 最多算到 99.8%（6214 點）：排名越前面 FFMI 差越少，體脂秤量歪一次就可能衝上去，
    /// 不設上限的話 share 接近 1 時分數會無限大。
    public static let physiqueShareCap = 0.998
    /// 參考表：FFMI（已身高校正）對到贏過幾成有在練的同性別的人，兩點之間直線內插。
    /// 數字是估的（NHANES III 一般男性平均 20.6–21.1、沒用藥運動員平均 21.8、上限約 25，Kouri 1995），
    /// 沒有「有在練的人」的直接資料；等有真實使用者分布再換。第一點以下是 0，最後一點以上照最後一點。
    /// 拆幾段相加：多行陣列 swift-format 要尾逗號、SwiftLint 不准。
    public static let malePhysiqueReference = maleLow + maleMiddle + maleHigh + maleTop
    public static let femalePhysiqueReference = femaleLow + femaleMiddle + femaleHigh + femaleTop
    private static let maleLow = [point(17, 0), point(18, 0.04), point(19, 0.13)]
    private static let maleMiddle = [point(20, 0.32), point(21, 0.57), point(22, 0.78)]
    private static let maleHigh = [point(23, 0.91), point(24, 0.97)]
    private static let maleTop = [point(25, 0.995), point(26, 0.9995)]
    private static let femaleLow = [point(13.5, 0), point(14.5, 0.04), point(15.5, 0.15)]
    private static let femaleMiddle = [point(16.3, 0.33), point(17, 0.55), point(17.8, 0.76)]
    private static let femaleHigh = [point(18.7, 0.90), point(19.6, 0.965)]
    private static let femaleTop = [point(20.6, 0.993), point(21.8, 0.9995)]
    private static func point(_ ffmi: Double, _ share: Double) -> PhysiqueReferencePoint {
        PhysiqueReferencePoint(ffmi: ffmi, share: share)
    }
    /// 體魄看最近幾次量測的平均、最多往回看幾天（2026-11-25 多米定，規則在 RealmAverage.swift）。
    public static let realmAverageCount = 3
    public static let realmAverageWindowDays = 90
    /// 隔了這麼多天（含）再練就是出關。21 沒有出處，是 2026-11-25 挑的，要改只改這裡。
    public static let returnGapDays = 21
    /// FFMI 身高校正：每公尺 6.3，以 1.8 公尺為基準（Kouri 1995 原文）。
    /// 2026-11-23 之前是 6.1，來源查不到；送審要附出處，改成論文的數字，網頁版一起改。
    public static let ffmiHeightCorrectionPerMeter = 6.3
    public static let ffmiReferenceHeightMeters = 1.8
    /// Epley 估計 1RM：重量 ×（1 + 次數 ÷ 30）。
    public static let epleyRepsDivisor: Double = 30
    /// 一筆修煉、一筆量測都沒有時的大境界序號（網頁版 realmMax 回 -1）。
    public static let noRealmIndex = -1

    // 表單、Siri、匯入共用的合理範圍，跟網頁版表單的 min、max 一樣（index.html L462–489）。
    public static let weightRangeKg = 30.0...200.0
    public static let bodyFatRangePercent = 3.0...60.0
    public static let leanMassRangeKg = 20.0...150.0
    public static let heightRangeCm = 120.0...230.0
    public static let repsRange = 1...50
    /// 居家功法一組做幾下的範圍：Strength Level 的徒手深蹲頂尖一欄是 138 下，留到 200。
    public static let homeRepsRange = 1...200
    /// 棒式撐幾秒的範圍：Strength Level 的棒式頂尖一欄是 166 秒，留到 10 分鐘。
    public static let holdSecondsRange = 1...600
    public static let setsRange = 1...20

    public static let stages = ["初期", "中期", "後期"]
    public static let levelNames = ["未入門", "入門", "小成", "大成", "圓滿", "化境"]

    public static let realms = [realm0, realm1, realm2, realm3, realm4, realm5]
    /// 到達每一期要的修為，共 18 個；位置就是 stageRank（大境界序號 × 3 + 期別）。
    /// 數字照 .vibe/修為制規則.md 第二節，是用 .vibe/tools/cultivation_sim.py 調出來的，要改先改那邊重跑。
    /// 一個大境界一行：多行陣列 swift-format 要尾逗號、SwiftLint 不准，拆開相加就兩邊都過。
    public static let stageThresholds: [Int] = lowerStageThresholds + upperStageThresholds
    private static let lowerStageThresholds = foundationStages + coreStages + nascentStages
    private static let upperStageThresholds = spiritStages + tribulationStages + ascensionStages
    private static let foundationStages = [0, 60, 300]
    private static let coreStages = [800, 1200, 1700]
    private static let nascentStages = [2300, 3400, 4700]
    private static let spiritStages = [6300, 7700, 9300]
    private static let tribulationStages = [11_000, 12_500, 14_000]
    private static let ascensionStages = [15_500, 18_000, 21_000]
    /// 照腿、推、拉、居家排，前三排每排四門、居家七門；記一筆表單、功法卡、雷達圖都照這個順序。
    /// 分幾行寫：多行陣列 swift-format 要尾逗號、SwiftLint 不准，單行就兩邊都過。
    public static let moves = gymMoves + homeMoves
    /// 要器材的十二門（成就只看這些，見 MoveGroup.gymRows）。
    public static let gymMoves = legMoves + pushMoves + pullMoves
    private static let legMoves = [squat, frontSquat, romanianDeadlift, hipThrust]
    private static let pushMoves = [bench, inclineBench, ohp, dip]
    private static let pullMoves = [dead, row, pull, curl]
    private static let homeMoves = homeFirstRow + homeSecondRow + [plank]
    private static let homeFirstRow = [pushUp, sitUp, airSquat]
    private static let homeSecondRow = [lunge, gluteBridge, superman]
    public static let ranks = [rank0, rank1, rank2, rank3, rank4, rank5]

    private static let realm0 = Realm(name: "築基", summary: "初入仙途", plainNote: "還是小菜雞")
    private static let realm1 = Realm(name: "金丹", summary: "靈氣凝聚", plainNote: "看得出有在練")
    private static let realm2 = Realm(name: "元嬰", summary: "脫離凡體", plainNote: "朋友開始問你怎麼練")
    private static let realm3 = Realm(name: "化神", summary: "神識成形", plainNote: "健身房的老面孔")
    private static let realm4 = Realm(name: "渡劫", summary: "承受天劫", plainNote: "路人會回頭看")
    private static let realm5 = Realm(name: "飛升", summary: "飄然成仙", plainNote: "練到天花板了")

    private static let squat = Move(
        key: .squat, name: "深蹲", artName: "坐馬樁", thresholds: [0.75, 1.0, 1.25, 1.5, 2.0],
        femaleThresholds: [0.525, 0.7, 0.875, 1.05, 1.4], usesBodyweight: false, group: .legs,
        unit: .load
    )
    private static let dead = Move(
        key: .dead, name: "硬舉", artName: "拔山式", thresholds: [1.0, 1.25, 1.5, 2.0, 2.5],
        femaleThresholds: [0.7, 0.875, 1.05, 1.4, 1.75], usesBodyweight: false, group: .pull,
        unit: .load
    )
    private static let bench = Move(
        key: .bench, name: "臥推", artName: "推山掌", thresholds: [0.5, 0.75, 1.0, 1.25, 1.5],
        femaleThresholds: [0.3, 0.45, 0.6, 0.75, 0.9], usesBodyweight: false, group: .push,
        unit: .load
    )
    private static let ohp = Move(
        key: .ohp, name: "肩推", artName: "托天式", thresholds: [0.35, 0.5, 0.65, 0.8, 1.0],
        femaleThresholds: [0.21, 0.3, 0.39, 0.48, 0.6], usesBodyweight: false, group: .push,
        unit: .load
    )
    private static let row = Move(
        key: .row, name: "划船", artName: "挽弓式", thresholds: [0.5, 0.75, 1.0, 1.25, 1.5],
        femaleThresholds: [0.3, 0.45, 0.6, 0.75, 0.9], usesBodyweight: false, group: .pull,
        unit: .load
    )
    private static let pull = Move(
        key: .pull, name: "引體向上", artName: "攀雲梯", thresholds: [1.03, 1.17, 1.33, 1.5, 1.67],
        femaleThresholds: [1.0, 1.1, 1.2, 1.33, 1.5], usesBodyweight: true, group: .pull,
        unit: .load
    )

    // 2026-11-18 擴成十二門加的六門。門檻怎麼來的寫在 .vibe/功法擴充草案.md：
    // 拿相近的舊功法乘 Strength Level 兩個動作在中級的比例，四捨五入到 0.05。
    // 女性照女性版規則，腿 ×0.7、推拉 ×0.6；臀推女性不打折（多米定的）；
    // 雙槓撐體跟引體向上一樣另訂，照次數換：男 3、8、12、18、25 下，女 1、3、6、10、15 下。
    private static let frontSquat = Move(
        key: .frontSquat, name: "前蹲", artName: "抱鼎樁",
        thresholds: [0.55, 0.7, 0.9, 1.05, 1.45],
        femaleThresholds: [0.385, 0.49, 0.63, 0.735, 1.015], usesBodyweight: false, group: .legs,
        unit: .load
    )
    private static let romanianDeadlift = Move(
        key: .romanianDeadlift, name: "羅馬尼亞硬舉", artName: "探海式",
        thresholds: [0.75, 0.95, 1.1, 1.5, 1.9],
        femaleThresholds: [0.525, 0.665, 0.77, 1.05, 1.33], usesBodyweight: false, group: .legs,
        unit: .load
    )
    private static let hipThrust = Move(
        key: .hipThrust, name: "臀推", artName: "架橋式",
        thresholds: [0.75, 1.0, 1.25, 1.5, 2.0],
        femaleThresholds: [0.75, 1.0, 1.25, 1.5, 2.0], usesBodyweight: false, group: .legs,
        unit: .load
    )
    private static let inclineBench = Move(
        key: .inclineBench, name: "上斜臥推", artName: "推月掌",
        thresholds: [0.4, 0.6, 0.8, 1.0, 1.2],
        femaleThresholds: [0.24, 0.36, 0.48, 0.6, 0.72], usesBodyweight: false, group: .push,
        unit: .load
    )
    private static let dip = Move(
        key: .dip, name: "雙槓撐體", artName: "撐柱式",
        thresholds: [1.1, 1.27, 1.4, 1.6, 1.83],
        femaleThresholds: [1.0, 1.1, 1.2, 1.33, 1.5], usesBodyweight: true, group: .push,
        unit: .load
    )
    private static let curl = Move(
        key: .curl, name: "槓鈴彎舉", artName: "捧丹手",
        thresholds: [0.25, 0.35, 0.5, 0.6, 0.7],
        femaleThresholds: [0.15, 0.21, 0.3, 0.36, 0.42], usesBodyweight: false, group: .pull,
        unit: .load
    )

    // 2026-12-12 加的第四排「居家」，門檻怎麼來的寫在 .vibe/功法擴充草案.md 第二段：
    // 一組做幾下照 Strength Level 的徒手次數標準（男女分開），入門＝新手欄（不到 1 下算 1 下）、
    // 小成＝初級、大成＝中級、圓滿＝中級與進階的中間、化境＝進階，十下以上四捨五入到 5。
    // 次數換成比值的方法跟雙槓撐體一樣（homeRatios），棒式直接比秒數。
    private static let pushUp = Move(
        key: .pushUp, name: "伏地挺身", artName: "伏虎式",
        thresholds: homeRatios([5, 20, 40, 50, 60]),
        femaleThresholds: homeRatios([1, 7, 20, 25, 30]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    private static let sitUp = Move(
        key: .sitUp, name: "仰臥起坐", artName: "鯉躍式",
        thresholds: homeRatios([5, 25, 55, 70, 90]),
        femaleThresholds: homeRatios([1, 15, 40, 60, 75]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    private static let airSquat = Move(
        key: .airSquat, name: "徒手深蹲", artName: "蹲山樁",
        thresholds: homeRatios([2, 25, 55, 75, 90]),
        femaleThresholds: homeRatios([1, 10, 40, 55, 70]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    private static let lunge = Move(
        key: .lunge, name: "弓箭步", artName: "弓步樁",
        thresholds: homeRatios([1, 15, 35, 50, 65]),
        femaleThresholds: homeRatios([1, 9, 25, 40, 50]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    private static let gluteBridge = Move(
        key: .gluteBridge, name: "臀橋", artName: "拱月橋",
        thresholds: homeRatios([1, 15, 40, 55, 70]),
        femaleThresholds: homeRatios([1, 10, 30, 45, 60]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    private static let superman = Move(
        key: .superman, name: "超人式", artName: "鵬展翅",
        thresholds: homeRatios([1, 8, 25, 35, 45]),
        femaleThresholds: homeRatios([1, 10, 25, 30, 40]), usesBodyweight: true, group: .home,
        unit: .reps
    )
    /// 棒式的門檻是秒數，不換算。
    private static let plank = Move(
        key: .plank, name: "棒式", artName: "鐵板橋",
        thresholds: [10, 40, 75, 95, 120],
        femaleThresholds: [15, 35, 60, 80, 95], usesBodyweight: true, group: .home,
        unit: .seconds
    )

    /// 「一組做幾下」換成比值：徒手做 reps 下的估計 1RM ÷ 體重。
    /// 用跟算紀錄同一個 e1rm，門檻與紀錄的比值才會一個位元都不差（做到剛好那幾下就算過）。
    private static func homeRatios(_ repsPerLevel: [Int]) -> [Double] {
        repsPerLevel.map { Formulas.e1rm(loadKg: 1, reps: $0) }
    }

    private static let rank0 = Rank(
        name: "雜役弟子", requiredDays: 0, requiredRealmIndex: -1,
        note: "挑水劈柴，先把宗門的路走熟"
    )
    private static let rank1 = Rank(
        name: "外門弟子", requiredDays: 8, requiredRealmIndex: -1,
        note: "名字已寫進宗門名冊"
    )
    private static let rank2 = Rank(
        name: "內門弟子", requiredDays: 24, requiredRealmIndex: -1,
        note: "修煉成了習慣，正式入了內門"
    )
    private static let rank3 = Rank(
        name: "真傳弟子", requiredDays: 50, requiredRealmIndex: 1,
        note: "結成金丹，宗門重點栽培"
    )
    private static let rank4 = Rank(
        name: "長老", requiredDays: 150, requiredRealmIndex: 2,
        note: "元嬰已成，坐鎮一方"
    )
    private static let rank5 = Rank(
        name: "太上長老", requiredDays: 300, requiredRealmIndex: 3,
        note: "化神有成，宗門底蘊"
    )

    // MARK: 週報（2026-12-15 加）

    /// 那週練了幾天（含）以上是完整版週報；1、2 天是短版，0 天是回來版。
    public static let weeklyFullMinDays = 3
    /// 「好久沒碰」只提醒總共記過幾筆以上的功法，練一兩次就放掉的不算。
    public static let weeklyUntouchedMinLifts = 3
    /// 推拉失衡：多的一邊是少的一邊的幾倍以上，而且多的一邊至少幾筆（2 比 1、2 比 0 算，1 比 0 不算）。
    public static let weeklyUnbalancedRatio = 2
    public static let weeklyUnbalancedMinLifts = 2
    /// 回來版列幾門。
    public static let weeklyComebackMoveCount = 3
    /// 回來版從上次打九折開始：槓鈴功法的重量、居家的次數、棒式的秒數都乘這個。
    public static let weeklyComebackFactor = 0.9
    /// 打折後的重量往下取到幾公斤的倍數：最小一對槓片是 1.25 公斤，兩邊加起來 2.5。
    public static let weeklyComebackKgStep = 2.5

    // MARK: 送給 AI 的資料（2026-12-15 加，AI 訂閱版規劃第二節）

    /// 追問某一門時帶那門最近幾筆。
    public static let aiRecentLiftCount = 8
}
