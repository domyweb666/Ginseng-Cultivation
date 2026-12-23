import Foundation
import RencanCore

/// 境界頁「今天」卡上的字（2026-12-23 多米定案介面重排）。語氣照園子與打關主那兩頁：
/// 白話、不用驚嘆號、不催人。能拔幾隻、還有幾發、今天練了哪幾門都是 RencanCore 的 TodaySummary 算的，
/// 這裡只把結果組成句子。第幾區第幾層、還剩幾格沿用打關主那頁的寫法（TowerText）。
enum TodayCardText {
    static let title = "今天"
    static let pull = "去拔"
    static let fight = "打關主"

    /// 「土裡有一隻可以拔」「土裡有 3 隻可以拔」
    static func ripeTitle(_ count: Int) -> String {
        count == 1 ? "土裡有一隻可以拔" : "土裡有 \(count) 隻可以拔"
    }

    /// 「昨天練腿種下的」；不只一塊、或放了幾天沒拔的不寫哪一天：「練腿、推種下的」。
    static func ripeNote(_ summary: TodaySummary) -> String {
        let groups = summary.ripeGroups.map(\.rawValue).joined(separator: "、")
        return (summary.isRipeFromYesterday ? "昨天練" : "練") + groups + "種下的"
    }

    /// 「還有 3 發大招」
    static func chargesTitle(_ count: Int) -> String {
        "還有 \(count) 發大招"
    }

    /// 「灶台 3 層，關主還剩 14 格」
    static func chargesNote(_ summary: TodaySummary, progress: TowerProgress) -> String {
        TowerText.place(progress) + "，關主" + TowerText.cellsLeft(summary.bossCellsLeft)
    }

    /// 「今天練了 2 門」
    static func liftsTitle(_ count: Int) -> String {
        "今天練了 \(count) 門"
    }

    /// 「坐馬樁・深蹲、推山掌・臥推」，寫法跟修煉清單的一列一樣。
    static func liftsNote(_ moves: [Move]) -> String {
        moves.map { $0.artName + "・" + $0.name }.joined(separator: "、")
    }
}
