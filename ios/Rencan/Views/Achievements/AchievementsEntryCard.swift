import RencanCore
import SwiftUI

/// 成就的入口：分析頁第一層的第四張結論卡（2026-12-23 介面重排，多米定案）。
/// 卡名旁邊有還沒點開看過的成就時掛小紅點，結論寫拿到幾張、有幾張新的，點了看所有成就。
/// 長相跟另外三張一樣（AnalysisCard），句子在 RencanCore 的 AnalysisHeadline。
/// 原本是設定頁最上面的深棕卡（2026-12-13 照豆鍵的入口 A：一排橫滑的小貼紙、最下面一列「所有成就」），
/// 這次搬到分析頁，設定頁只放設定；小貼紙那一排拿掉，要看哪一張進所有成就再點。
struct AchievementsEntryCard: View {
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    let digest: Digest

    var body: some View {
        switch reportResult {
        case .success(let report):
            card(report)
        case .failure(let error):
            // 算不出來時照實說，不把整張卡藏起來。
            Text(RencanError.message(for: error))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .rencanCard()
        }
    }

    private var reportResult: Result<AchievementReport, Error> {
        Result { try achievements.report(for: digest, revision: store.revision) }
    }

    /// 「新的」是拿到了、還沒點開看過的（AchievementCenter 記的），跟分頁列分析那格的小紅點同一件事。
    private func card(_ report: AchievementReport) -> some View {
        let newCount = report.statuses.filter { achievements.isNew($0) }.count
        let headline = AnalysisHeadline.achievements(
            earnedCount: report.earnedCount, newCount: newCount
        )
        return AnalysisCard(
            title: AchievementText.title, headline: headline, hasBadge: newCount >= 1,
            identifier: "achievements-entry",
            action: { flow.sheet = .achievements },
            thumbnail: {
                Image(systemName: "rosette")
                    .font(RencanType.title2)
                    .foregroundStyle(Color.rencan.strong)
            }
        )
    }
}
