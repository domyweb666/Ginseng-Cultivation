import RencanCore
import SwiftUI

/// 這一張卡自己的版面常數。
private enum Metrics {
    /// 卡片標題列、最下面那列的左右內距
    static let cardInset: CGFloat = 18
    /// 橫排小卡：寬、貼紙大小、圓角、內距
    static let itemWidth: CGFloat = 128
    static let stickerSize: CGFloat = 88
    static let itemCornerRadius: CGFloat = 16
    static let itemHorizontalPadding: CGFloat = 6
    static let itemTopPadding: CGFloat = 8
    static let itemBottomPadding: CGFloat = 10
    static let itemSpacing: CGFloat = 2
    /// 橫排最多放幾張
    static let highlightLimit = 6
    /// 分隔線
    static let hairline: CGFloat = 1
}

/// 設定頁最上面的成就入口（2026-12-13 照豆鍵的入口 A）：深棕卡，標題與拿到幾張，
/// 一排橫滑的小貼紙卡（最近拿到的、走得最遠的），每張寫拿到那天或走了幾成，最下面一列「所有成就 ›」。
/// 點一張小卡看那張的詳情，點最下面那列看全部。
struct AchievementsEntryCard: View {
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    @ScaledMetric(relativeTo: .body) private var itemWidth = Metrics.itemWidth
    @ScaledMetric(relativeTo: .body) private var stickerSize = Metrics.stickerSize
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
        let shape = RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        return VStack(alignment: .leading, spacing: 0) {
            header(report)
            strip(report)
            Rectangle()
                .fill(Color.rencan.achievementSeparator)
                .frame(height: Metrics.hairline)
            seeAllRow
        }
        .background(Color.rencan.achievementBackground, in: shape)
        .clipShape(shape)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("achievements-entry")
    }

    private func header(_ report: AchievementReport) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(AchievementText.title)
                .font(RencanType.term)
                .foregroundStyle(Color.rencan.achievementCream)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(AchievementText.score(report))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.achievementCreamSecondary)
        }
        .padding(.horizontal, Metrics.cardInset)
        .padding(.top, RencanLayout.groupSpacing + RencanLayout.barGap)
    }

    private func strip(_ report: AchievementReport) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: RencanLayout.itemSpacing + RencanLayout.barGap) {
                ForEach(report.highlights(limit: Metrics.highlightLimit)) { status in
                    item(status)
                }
            }
            .padding(.horizontal, Metrics.cardInset - RencanLayout.barGap)
            .padding(.vertical, RencanLayout.groupSpacing)
        }
    }

    /// 一張小卡：貼紙、名稱、拿到那天或走了幾成。剛拿到還沒看過的右上角掛「新」。
    private func item(_ status: AchievementStatus) -> some View {
        let isNew = achievements.isNew(status)
        let shape = RoundedRectangle(cornerRadius: Metrics.itemCornerRadius)
        return Button {
            flow.sheet = .achievement(status.achievement.code)
        } label: {
            VStack(spacing: Metrics.itemSpacing) {
                AchievementSeal(status: status, size: stickerSize)
                Text(AchievementText.shownName(status))
                    .font(RencanType.termBody)
                    .foregroundStyle(Color.rencan.achievementCream)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
                Text(AchievementText.shortLine(status, today: digest.today))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.achievementCreamSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.itemHorizontalPadding)
            .padding(.top, Metrics.itemTopPadding)
            .padding(.bottom, Metrics.itemBottomPadding)
            .frame(width: itemWidth)
            .background(Color.rencan.achievementCard, in: shape)
            .overlay(alignment: .topTrailing) {
                if isNew {
                    AchievementNewTag()
                        .padding(RencanLayout.barGap)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(AchievementPressStyle())
        .accessibilityLabel(AchievementText.spoken(status, today: digest.today, isNew: isNew))
        .accessibilityIdentifier("achievement-" + status.achievement.code)
    }

    private var seeAllRow: some View {
        Button {
            flow.sheet = .achievements
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                Image(systemName: "seal")
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.bright)
                    .accessibilityHidden(true)
                Text(AchievementText.seeAll)
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.achievementCream)
                Spacer(minLength: RencanLayout.itemSpacing)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.achievementCreamTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Metrics.cardInset)
            .frame(minHeight: RencanLayout.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("achievements-all")
    }
}
