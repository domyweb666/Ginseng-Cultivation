import Foundation

// 網頁版 index.html L234–249 的 sectOf，一行對一行搬過來（名稱對照見 Formulas.swift 檔頭）。
// 跟網頁版不同的地方：六階的境界門檻照名字對到修為制的六境（2026-12-09，表在 Tables.swift），
// 真傳弟子要金丹、長老要元嬰、太上長老要化神，內門以下不看境界；
// 客卿要元嬰、客卿長老要化神，比對應的正式身分各高一個大境界，所以寫在這裡，不從階級表查。
// 從 Formulas.swift 拆出來只因為 SwiftLint 一個檔最多 400 行；它仍是 Formulas 的一部分。

/// 宗門身分。
public struct SectStatus: Equatable {
    public let rankIndex: Int
    public let title: String
    public let note: String
    public let next: String
    /// 境界頁宗門小卡用的短句（例如「再 8 天升外門」），一行要放得下標題旁邊。
    /// 階級名只取前兩個字，跟分析頁宗門卡的六階縮寫一樣。完整句子留給分析頁與旁白。
    public let shortNext: String
    public let progressPercent: Double
}

extension Formulas {
    /// RANKS 表裡的位置：內門弟子、真傳弟子、長老。
    private static let innerDiscipleRankIndex = 2
    private static let trueDiscipleRankIndex = 3
    private static let elderRankIndex = 4
    /// 境界到這裡、天數還不夠的人先當客卿（元嬰）、客卿長老（化神）。
    private static let guestRealmIndex = 2
    private static let guestElderRealmIndex = 3
    /// 修煉滿這麼多天、境界沒跟上，升執事。
    private static let stewardMinimumDays = 100
    /// 進度條最少畫這麼多，才看得到一點點。
    private static let minimumPercent: Double = 3
    private static let fullPercent: Double = 100
    /// 短句裡的階級名只留前幾個字（外門弟子→外門、太上長老→太上）。
    private static let shortRankNameLength = 2

    /// 宗門身分：同時看修煉天數與曾到達的最高大境界。元嬰以上但天數不夠先當客卿，
    /// 天數超過 100 天但境界沒跟上是執事（照現在的階級表，只會出現內門執事）。
    public static func sectOf(trainDays: Int, realmIndex rawRealmIndex: Int) -> SectStatus {
        // 序號夾在表的範圍裡，離譜的輸入才不會查表查出界。
        let highestRealmIndex = Tables.realms.count - 1
        let realmIndex = max(Tables.noRealmIndex, min(highestRealmIndex, rawRealmIndex))
        let reached = Tables.ranks.lastIndex { rank in
            trainDays >= rank.requiredDays && realmIndex >= rank.requiredRealmIndex
        }
        let rankIndex = reached ?? 0
        if realmIndex >= guestElderRealmIndex && rankIndex < elderRankIndex {
            return guestStatus(
                title: "客卿長老", targetRankIndex: elderRankIndex, rankIndex: rankIndex,
                trainDays: trainDays, realmIndex: realmIndex
            )
        }
        if realmIndex >= guestRealmIndex && rankIndex < trueDiscipleRankIndex {
            return guestStatus(
                title: "客卿", targetRankIndex: trueDiscipleRankIndex, rankIndex: rankIndex,
                trainDays: trainDays, realmIndex: realmIndex
            )
        }
        return regularStatus(rankIndex: rankIndex, trainDays: trainDays, realmIndex: realmIndex)
    }

    private static func guestStatus(
        title: String, targetRankIndex: Int, rankIndex: Int, trainDays: Int, realmIndex: Int
    ) -> SectStatus {
        let target = Tables.ranks[targetRankIndex]
        let realmName = Tables.realms[realmIndex].name
        let percent = Double(trainDays) / Double(target.requiredDays) * fullPercent
        return SectStatus(
            rankIndex: rankIndex, title: title,
            note: "實力到了\(realmName)，用客卿的身分進宗門",
            next: "再修煉 \(target.requiredDays - trainDays) 天，轉成正式\(target.name)",
            shortNext: "再 \(target.requiredDays - trainDays) 天轉正式\(shortName(target))",
            progressPercent: max(minimumPercent, min(fullPercent, percent))
        )
    }

    private static func regularStatus(
        rankIndex: Int, trainDays: Int, realmIndex: Int
    ) -> SectStatus {
        let rank = Tables.ranks[rankIndex]
        guard rankIndex + 1 < Tables.ranks.count else {
            return SectStatus(
                rankIndex: rankIndex, title: rank.name, note: rank.note, next: "已經是宗門最高位",
                shortNext: "已經是最高位", progressPercent: fullPercent
            )
        }
        let nextRank = Tables.ranks[rankIndex + 1]
        var needs: [String] = []
        var shortNeeds: [String] = []
        var percent = fullPercent
        if trainDays < nextRank.requiredDays {
            needs.append("再修煉 \(nextRank.requiredDays - trainDays) 天")
            shortNeeds.append("再 \(nextRank.requiredDays - trainDays) 天")
            let span = Double(nextRank.requiredDays - rank.requiredDays)
            let raw = Double(trainDays - rank.requiredDays) / span * fullPercent
            percent = max(minimumPercent, min(fullPercent, raw))
        }
        if realmIndex < nextRank.requiredRealmIndex {
            let realmName = Tables.realms[nextRank.requiredRealmIndex].name
            needs.append("突破到\(realmName)")
            // 只差境界時寫「突破金丹」，跟天數一起時寫「＋金丹」。
            shortNeeds.append(shortNeeds.isEmpty ? "突破\(realmName)" : "＋\(realmName)")
        }
        var title = rank.name
        var note = rank.note
        let isSenior = trainDays >= stewardMinimumDays && trainDays >= nextRank.requiredDays
        let isRealmBehind = realmIndex < nextRank.requiredRealmIndex
        if rankIndex <= innerDiscipleRankIndex && isSenior && isRealmBehind {
            title = (rankIndex == innerDiscipleRankIndex ? "內門" : "外門") + "執事"
            note = "修煉 \(trainDays) 天，資歷深厚，掌管宗門事務"
        }
        return SectStatus(
            rankIndex: rankIndex, title: title, note: note,
            next: needs.joined(separator: "、") + "，升\(nextRank.name)",
            shortNext: shortNeeds.joined() + "升\(shortName(nextRank))", progressPercent: percent
        )
    }

    private static func shortName(_ rank: Rank) -> String {
        String(rank.name.prefix(shortRankNameLength))
    }
}
