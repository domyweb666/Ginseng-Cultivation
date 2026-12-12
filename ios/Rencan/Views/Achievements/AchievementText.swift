import Foundation
import RencanCore

/// 成就畫面上的字（2026-12-10）。語氣照設計文件：不用驚嘆號、不誇人、不寫加油、寫「拿到」；
/// 沒拿到的只寫走了幾成，不寫還差多少。
enum AchievementText {
    static let title = "成就"
    static let seeAll = "所有成就"
    static let newTag = "新"
    /// 秘密沒拿到時的名稱與條件。
    static let secretName = "？？？"
    static let secretCondition = "先不說。碰到了就知道。"
    /// 秘密沒拿到時印章上的字。
    static let secretGlyph = "？"
    /// 詳情頁（照豆鍵）：沒拿到的膠囊、拖著轉的提示、關閉鈕。
    static let notYet = "還沒拿到"
    static let hintEarned = "拖著轉轉看，光會跟著走"
    static let hintLocked = "還沒拿到，也可以拿起來轉"
    static let close = "關閉"

    /// 「已拿到 5／30 張」
    static func score(_ report: AchievementReport) -> String {
        "已拿到 \(report.earnedCount)／\(report.total) 張"
    }

    static func shownName(_ status: AchievementStatus) -> String {
        hidesSecret(status) ? secretName : status.achievement.name
    }

    static func shownCondition(_ status: AchievementStatus) -> String {
        hidesSecret(status) ? secretCondition : status.achievement.condition
    }

    /// 格子與詳情下面那一行：拿到那天，或走了幾成（秘密沒拿到的什麼都不寫）。
    static func progressLine(_ status: AchievementStatus, today: String) -> String {
        if let earnedOn = status.earnedOn {
            return DayStamp.monthDay(earnedOn, today: today) + "拿到"
        }
        return hidesSecret(status) ? "" : "走了 \(percent(status))%"
    }

    /// 旁白唸的一整句：名稱、拿到了沒、條件。
    static func spoken(_ status: AchievementStatus, today: String, isNew: Bool) -> String {
        let state = status.isEarned ? progressLine(status, today: today) : "還沒拿到"
        let parts = [shownName(status), state, shownCondition(status)]
        return (isNew ? [newTag] + parts : parts).joined(separator: "，")
    }

    /// 橫幅：一張寫名稱，好幾張寫張數。
    static func bannerTitle(_ statuses: [AchievementStatus]) -> String {
        guard statuses.count == 1, let only = statuses.first else {
            return "拿到 \(statuses.count) 張成就"
        }
        return "拿到成就：" + only.achievement.name
    }

    /// 入口卡小卡下面那一行：「12/9 拿到」「走了 40%」，秘密沒拿到的寫「還沒拿到」。
    static func shortLine(_ status: AchievementStatus, today: String) -> String {
        if let earnedOn = status.earnedOn {
            return DayStamp.short(earnedOn, today: today) + " 拿到"
        }
        return hidesSecret(status) ? notYet : "走了 \(percent(status))%"
    }

    /// 詳情上面膠囊裡的字：拿到那天、走了幾成，秘密沒拿到的寫「還沒拿到」。
    static func pill(_ status: AchievementStatus, today: String) -> String {
        let line = progressLine(status, today: today)
        return line.isEmpty ? notYet : line
    }

    private static func hidesSecret(_ status: AchievementStatus) -> Bool {
        status.achievement.isSecret && !status.isEarned
    }

    private static let percentScale: Double = 100

    /// 進度的百分比，無條件捨去：還沒到就不會寫成 100。
    static func percent(_ status: AchievementStatus) -> Int {
        Int((status.progress * percentScale).rounded(.down))
    }
}
