import AppIntents
import RencanCore
import SwiftData

// Siri 的兩個 intent 共用的東西（組塊 H）：跟 app 同一個資料庫、畫面摘要、功法的選項。

extension AppServices {
    /// 整個程序只建一次的那一份。intent 在 app 沒開的時候也會跑，拿不到 SwiftUI 的 environment；
    /// app 與 intent 各建一個資料庫的話，Siri 記的那筆要等 app 重開才看得到。
    private static var cached: AppServices?

    /// app 與 intent 共用的資料庫與 StoreService。建不起來就丟錯誤，不給空殼。
    static func shared() throws -> AppServices {
        if let cached { return cached }
        let made = try AppServices.make(inMemory: UITestSupport.isUITest)
        cached = made
        return made
    }

    /// 現在的畫面摘要。跟 RootTabView、小工具快照拿的是 StoreService 同一份快取（今天用 DayStamp），
    /// Siri 講的數字跟畫面上才會是同一份；資料沒變就不重算。
    func digest() throws -> Digest {
        try store.digest(today: DayStamp.today)
    }
}

/// Siri 與捷徑裡的「功法」選項。顯示名是動作名，功法名當同義詞，講哪一個都認得（PRD S17）。
/// App Intents 在編譯時就把這些字抽走，只能寫字面值，不能從 Tables.moves 組出來；
/// Tables 的動作名或功法名改了，這裡要跟著改。
enum MoveChoice: String, AppEnum {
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

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "功法"

    // 多行字面值 swift-format 要尾逗號、SwiftLint 不准；這裡非寫字面值不可，只在這一段關掉那條。
    // swiftlint:disable trailing_comma
    static let caseDisplayRepresentations: [MoveChoice: DisplayRepresentation] = [
        .squat: DisplayRepresentation(title: "深蹲", subtitle: "坐馬樁", synonyms: ["坐馬樁"]),
        .dead: DisplayRepresentation(title: "硬舉", subtitle: "拔山式", synonyms: ["拔山式"]),
        .bench: DisplayRepresentation(title: "臥推", subtitle: "推山掌", synonyms: ["推山掌"]),
        .ohp: DisplayRepresentation(title: "肩推", subtitle: "托天式", synonyms: ["托天式"]),
        .row: DisplayRepresentation(title: "划船", subtitle: "挽弓式", synonyms: ["挽弓式"]),
        .pull: DisplayRepresentation(title: "引體向上", subtitle: "攀雲梯", synonyms: ["攀雲梯"]),
        .frontSquat: DisplayRepresentation(title: "前蹲", subtitle: "抱鼎樁", synonyms: ["抱鼎樁"]),
        .romanianDeadlift: DisplayRepresentation(
            title: "羅馬尼亞硬舉", subtitle: "探海式", synonyms: ["探海式", "羅馬尼亞"]
        ),
        .hipThrust: DisplayRepresentation(title: "臀推", subtitle: "架橋式", synonyms: ["架橋式"]),
        .inclineBench: DisplayRepresentation(
            title: "上斜臥推", subtitle: "推月掌", synonyms: ["推月掌"]
        ),
        .dip: DisplayRepresentation(
            title: "雙槓撐體", subtitle: "撐柱式", synonyms: ["撐柱式", "雙槓"]
        ),
        .curl: DisplayRepresentation(title: "槓鈴彎舉", subtitle: "捧丹手", synonyms: ["捧丹手", "彎舉"]),
        // 2026-12-12 居家七門。重量那一題說 0；棒式的「次數」說撐了幾秒。
        .pushUp: DisplayRepresentation(title: "伏地挺身", subtitle: "伏虎式", synonyms: ["伏虎式"]),
        .sitUp: DisplayRepresentation(title: "仰臥起坐", subtitle: "鯉躍式", synonyms: ["鯉躍式"]),
        .airSquat: DisplayRepresentation(title: "徒手深蹲", subtitle: "蹲山樁", synonyms: ["蹲山樁"]),
        .lunge: DisplayRepresentation(title: "弓箭步", subtitle: "弓步樁", synonyms: ["弓步樁"]),
        .gluteBridge: DisplayRepresentation(title: "臀橋", subtitle: "拱月橋", synonyms: ["拱月橋"]),
        .superman: DisplayRepresentation(title: "超人式", subtitle: "鵬展翅", synonyms: ["鵬展翅"]),
        .plank: DisplayRepresentation(title: "棒式", subtitle: "鐵板橋", synonyms: ["鐵板橋"]),
    ]
    // swiftlint:enable trailing_comma

    /// 對到規則引擎 Tables 裡的那門功法（代號同字）。對不到是 nil，intent 會回「不認得的功法」。
    var tableMove: Move? {
        Tables.moves.first { $0.key.rawValue == rawValue }
    }
}
