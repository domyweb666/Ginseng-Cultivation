import RencanCore
import SwiftUI
import VeggieKit

/// 這一張卡自己的版面常數。
private enum Metrics {
    /// 區塊標題比卡片邊再縮進一點、卡片的左右內距（跟設定頁其他區一樣）
    static let titleInset: CGFloat = 4
    static let cardInset: CGFloat = 16
    /// 橫排小印章的大小、一格的寬
    static let sealSize: CGFloat = 52
    static let itemWidth: CGFloat = 72
    /// 橫排最多放幾張
    static let highlightLimit = 6
    /// 「新」往右上推出印章多少（2026-12-10 CI 截圖：貼著右上角時蓋到印章的字，像「鈞」只剩一半）。
    /// 一格比印章寬 20，右邊有 10 的空可以推出去。
    static let newTagOutset: CGFloat = 10
}

/// 設定頁最上面的成就入口（2026-12-10，照豆鍵的入口 A）：標題與拿到幾張，
/// 一排橫滑的小印章（最近拿到的、走得最遠的），最下面一列「所有成就 ›」。
/// 點一張小印章看那張的詳情，點最下面那列看全部。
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
        }
    }

    private var reportResult: Result<AchievementReport, Error> {
        Result { try achievements.report(for: digest, revision: store.revision) }
    }

    private func card(_ report: AchievementReport) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: AchievementText.title)
                Spacer()
                Text(AchievementText.score(report))
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .padding(.horizontal, Metrics.titleInset)
            VStack(alignment: .leading, spacing: 0) {
                strip(report)
                RowDivider()
                seeAllRow
            }
            .padding(.horizontal, Metrics.cardInset)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("achievements-entry")
    }

    private func strip(_ report: AchievementReport) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: RencanLayout.groupSpacing) {
                ForEach(report.highlights(limit: Metrics.highlightLimit)) { status in
                    item(status)
                }
            }
            .padding(.vertical, RencanLayout.groupSpacing)
        }
    }

    /// 一格：小印章、名稱。剛拿到還沒看過的右上角掛「新」。
    private func item(_ status: AchievementStatus) -> some View {
        let isNew = achievements.isNew(status)
        return Button {
            flow.sheet = .achievement(status.achievement.code)
        } label: {
            VStack(spacing: RencanLayout.barGap) {
                AchievementSeal(status: status, size: Metrics.sealSize)
                    .stickerIdleFloat(isActive: status.isEarned, seed: status.achievement.code)
                    .overlay(alignment: .topTrailing) {
                        if isNew {
                            AchievementNewTag()
                                .offset(x: Metrics.newTagOutset, y: -Metrics.newTagOutset)
                        }
                    }
                Text(AchievementText.shownName(status))
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
            }
            .frame(width: Metrics.itemWidth)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AchievementText.spoken(status, today: digest.today, isNew: isNew))
        .accessibilityIdentifier("achievement-" + status.achievement.code)
    }

    private var seeAllRow: some View {
        Button {
            flow.sheet = .achievements
        } label: {
            VeggieRow(icon: "seal", title: AchievementText.seeAll, accessory: .push)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("achievements-all")
    }
}
