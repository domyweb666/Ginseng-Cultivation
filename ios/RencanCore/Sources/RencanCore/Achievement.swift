import Foundation

// 成就（2026-12-10，設計在 .uiux/成就-2026-12-10/成就設計.md）。照豆鍵定案的原則：
// 只當紀念品，不催、不發通知、不解鎖任何功能；不做連續天數，改「加起來幾天」；
// 沒拿到的只給進度，不寫還差多少；同一件事用不同門檻拆成好幾張，沒有銅銀金。
// 拿到沒拿到、哪天拿到，全部從紀錄推出來（AchievementJudge.swift），不另外存檔：
// 匯入匯出、刪紀錄都自動一致。app 只另外記「看過了沒」這種畫面狀態。

/// 成就的五類。順序就是成就頁由上到下。
public enum AchievementCategory: String, CaseIterable {
    case training
    case gong
    case physique
    case realm
    case secret

    public var title: String {
        switch self {
        case .training:
            return "修煉"
        case .gong:
            return "功法"
        case .physique:
            return "體魄"
        case .realm:
            return "境界與宗門"
        case .secret:
            return "秘密"
        }
    }
}

/// 一張成就看的是哪一個數字。每個數字由早到晚只會往上走（累計、歷來最高），
/// 拿到那天就是第一次到門檻的那一天。
public enum AchievementMetric {
    /// 有修煉的日子加起來幾天
    case trainDays
    /// 槓上的重量 × 次數 × 組數，加起來幾公斤
    case liftedKg
    /// 停了 21 天以上又回來練（有就是 1）
    case returned
    /// 任一門功法到過的最高等級
    case bestMoveLevel
    /// 腿、推、拉三排裡，有一門到入門以上的有幾排
    case coveredGroups
    /// 練過幾門不同的功法
    case distinctMoves
    /// 記了幾次體組成
    case measurementCount
    /// 量到體脂在門檻以內（有就是 1）
    case stableBodyFat
    /// 近三次平均的 FFMI 比以前都高，累計幾次（第一次量的不算）
    case physiqueHighs
    /// 第一次量到那天為止隔了幾天
    case measuringSpanDays
    /// 到過的最高期別序號（大境界序號 × 3 + 期別）
    case stageRank
    /// 宗門身分到過的最高一階（Tables.ranks 的位置）
    case sectRank
    /// 半夜記過修煉（有就是 1）
    case midnightLift
    /// 除夕記過修煉（有就是 1）
    case newYearsEveLift
    /// 2 月 29 日記過修煉（有就是 1）
    case leapDayLift
}

/// 一張成就的定義。名稱、條件、印章字是給人看的，語氣照設計文件：不用驚嘆號、不誇人、寫「拿到」。
public struct Achievement: Equatable, Identifiable {
    /// 代號，例如 X01。畫面的識別碼（achievement-X01）與「看過了沒」的紀錄都用它。
    public let code: String
    public let category: AchievementCategory
    public let name: String
    /// 條件句。秘密那幾張沒拿到時畫面不顯示這句。
    public let condition: String
    /// 印章上的那一個字。
    public let glyph: String
    public let metric: AchievementMetric
    /// metric 的數字到這裡就拿到。全部暫定，等多米真機用一陣子再調。
    public let goal: Double

    public var id: String { code }
    public var isSecret: Bool { category == .secret }
    /// 之後換成貼紙圖時的圖名：Assets 裡有這張就用圖，沒有就畫印章（app 的 AchievementSeal）。
    public var imageName: String { "achievement-" + code }
}

/// 一張成就現在的樣子。
public struct AchievementStatus: Equatable, Identifiable {
    public let achievement: Achievement
    /// 第一次到門檻那天（yyyy-MM-dd）；還沒拿到是 nil。
    public let earnedOn: String?
    /// 走到幾成，0 到 1；拿到了是 1。秘密的沒拿到一律 0，不透露。
    public let progress: Double

    public var id: String { achievement.code }
    public var isEarned: Bool { earnedOn != nil }
}

/// 全部成就算一次的結果。
public struct AchievementReport: Equatable {
    /// 照目錄（AchievementCatalog.all）的順序。
    public let statuses: [AchievementStatus]

    public var total: Int { statuses.count }
    public var earnedCount: Int { statuses.filter(\.isEarned).count }
    public var earnedCodes: Set<String> {
        Set(statuses.filter(\.isEarned).map(\.achievement.code))
    }

    public func statuses(in category: AchievementCategory) -> [AchievementStatus] {
        statuses.filter { $0.achievement.category == category }
    }

    public func status(code: String) -> AchievementStatus? {
        statuses.first { $0.achievement.code == code }
    }

    /// 設定頁入口卡那一排：最近拿到的在前，接著是走得最遠、還沒拿到的（秘密不放）。
    /// 同一天拿到、進度一樣的照目錄順序。
    public func highlights(limit: Int) -> [AchievementStatus] {
        let indexed = Array(statuses.enumerated())
        let earned = indexed.filter { $0.element.isEarned }.sorted { left, right in
            let leftDay = left.element.earnedOn ?? ""
            let rightDay = right.element.earnedOn ?? ""
            return leftDay == rightDay ? left.offset < right.offset : leftDay > rightDay
        }
        let pending = indexed.filter { pair in
            !pair.element.isEarned && !pair.element.achievement.isSecret
        }
        let closest = pending.sorted { left, right in
            let leftProgress = left.element.progress
            let rightProgress = right.element.progress
            guard leftProgress != rightProgress else { return left.offset < right.offset }
            return leftProgress > rightProgress
        }
        return (earned + closest).prefix(max(0, limit)).map { $0.element }
    }
}
