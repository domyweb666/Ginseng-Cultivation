import Foundation
import Observation
import RencanCore

/// 橫幅上要說的那幾張。同樣幾張再出一次也要重新計時，所以帶一個 id。
struct AchievementBannerContent: Equatable, Identifiable {
    let id = UUID()
    let statuses: [AchievementStatus]
}

/// 成就這邊 app 自己要記的事（2026-12-10）：哪幾張點開看過、哪幾張出過橫幅、現在有沒有橫幅。
/// 拿到沒拿到、哪天拿到不存，每次從紀錄算（RencanCore 的 AchievementJudge），匯入匯出自動一致。
/// 設定頁入口卡、成就頁、詳情、橫幅、分頁列的小紅點看同一份，所以是從 environment 注入的服務。
/// 只在 UserDefaults 存兩串代號，不動 SwiftData 模型，資料庫不用遷移。
@MainActor
@Observable
final class AchievementCenter {
    /// 現在要出的橫幅；nil 是沒有。
    var banner: AchievementBannerContent?
    /// 點開詳情看過的（「新」與小紅點看它）。
    private(set) var seenCodes: Set<String>
    /// 出過橫幅的。nil 是還沒記過底（剛更新到有成就的版本、剛清除資料）。
    @ObservationIgnored private var announcedCodes: Set<String>?
    /// nil 是 UI 測試：只記在記憶體，每次開 app 從乾淨狀態開始（跟記憶體資料庫一樣）。
    private let defaults: UserDefaults?
    @ObservationIgnored private var cached: CachedAchievementReport?

    /// 橫幅停留秒數。
    static let bannerSeconds: Double = 4
    private static let seenKey = "achievements.seen"
    private static let announcedKey = "achievements.announced"

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        seenCodes = Set(defaults?.stringArray(forKey: Self.seenKey) ?? [])
        announcedCodes = defaults?.stringArray(forKey: Self.announcedKey).map { Set($0) }
    }

    /// 全部成就現在的樣子。資料沒變（存檔次數、今天、身高、性別都一樣）就回上次算好的，
    /// 入口卡、成就頁、橫幅一起看時不會各算一次。
    func report(for digest: Digest, revision: Int) throws -> AchievementReport {
        let key = AchievementReportKey(
            revision: revision, today: digest.today, heightCm: digest.heightCm, sex: digest.sex
        )
        if let cached, cached.key == key {
            return cached.report
        }
        let made = try AchievementJudge.report(for: digest, timeZone: .autoupdatingCurrent)
        cached = CachedAchievementReport(key: key, report: made)
        return made
    }

    /// 比對這次拿到的與出過橫幅的，新的才出橫幅，好幾張合成一條。
    /// 還沒記過底時只記底、不出橫幅：以前的紀錄早就拿到的，不該一打開就跳一條，
    /// 讓入口卡上的「新」與分頁列的小紅點自己被發現。
    func announce(_ report: AchievementReport) {
        let earned = report.earnedCodes
        guard let announced = announcedCodes else {
            storeAnnounced(earned)
            return
        }
        let fresh = report.statuses.filter { status in
            status.isEarned && !announced.contains(status.achievement.code)
        }
        guard !fresh.isEmpty else { return }
        storeAnnounced(announced.union(earned))
        banner = AchievementBannerContent(statuses: fresh)
    }

    /// 拿到了、還沒點開看過。
    func isNew(_ status: AchievementStatus) -> Bool {
        status.isEarned && !seenCodes.contains(status.achievement.code)
    }

    func hasNew(in report: AchievementReport) -> Bool {
        report.statuses.contains { isNew($0) }
    }

    /// 點開詳情看過了，「新」與小紅點消掉。
    func markSeen(_ code: String) {
        guard !seenCodes.contains(code) else { return }
        seenCodes.insert(code)
        defaults?.set(seenCodes.sorted(), forKey: Self.seenKey)
    }

    /// 清除所有資料時一起清：成就跟著紀錄歸零，下次從記底開始。
    func reset() {
        seenCodes = []
        announcedCodes = nil
        banner = nil
        cached = nil
        defaults?.removeObject(forKey: Self.seenKey)
        defaults?.removeObject(forKey: Self.announcedKey)
    }

    private func storeAnnounced(_ codes: Set<String>) {
        announcedCodes = codes
        defaults?.set(codes.sorted(), forKey: Self.announcedKey)
    }
}

/// 成就快取的鍵：有一格不一樣就重算（跟畫面摘要的快取同一組）。
private struct AchievementReportKey: Equatable {
    let revision: Int
    let today: String
    let heightCm: Double?
    let sex: Sex?
}

private struct CachedAchievementReport {
    let key: AchievementReportKey
    let report: AchievementReport
}
