import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 區塊標題比卡片邊再縮進一點
    static let titleInset: CGFloat = 4
    /// 格子裡的印章大小、格子的內距
    static let sealSize: CGFloat = 72
    static let cellPadding: CGFloat = 14
}

/// 所有成就（從設定頁入口卡彈出來）：最上面「已拿到 n／總數 張」，下面一類一區、兩欄格子；
/// 字放到很大時改一欄。點一格看那張的詳情。
struct AchievementsView: View {
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let digest: Digest
    /// 點開詳情的那一張
    @State private var picked: AchievementStatus?

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: AchievementText.title, dismissLabel: "關閉")
            ScrollView {
                content
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .padding(.bottom, RencanLayout.sectionSpacing)
            }
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .sheet(item: $picked) { status in
            AchievementDetailView(code: status.achievement.code, digest: digest)
        }
    }

    private var reportResult: Result<AchievementReport, Error> {
        Result { try achievements.report(for: digest, revision: store.revision) }
    }

    @ViewBuilder private var content: some View {
        switch reportResult {
        case .success(let report):
            VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
                Text(AchievementText.score(report))
                    .font(RencanType.title3)
                    .padding(.horizontal, Metrics.titleInset)
                    .accessibilityIdentifier("achievements-score")
                ForEach(AchievementCategory.allCases, id: \.self) { category in
                    section(category, statuses: report.statuses(in: category))
                }
            }
        case .failure(let error):
            Text(RencanError.message(for: error))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
        }
    }

    private var columns: [GridItem] {
        let column = GridItem(.flexible(), spacing: RencanLayout.groupSpacing)
        return dynamicTypeSize.isAccessibilitySize ? [column] : [column, column]
    }

    /// 一類：標題與這一類拿到幾張，下面格子。
    private func section(
        _ category: AchievementCategory, statuses: [AchievementStatus]
    ) -> some View {
        let earned = statuses.filter(\.isEarned).count
        return VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: category.title)
                Spacer()
                Text(verbatim: "\(earned)／\(statuses.count)")
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .padding(.horizontal, Metrics.titleInset)
            LazyVGrid(columns: columns, spacing: RencanLayout.groupSpacing) {
                ForEach(statuses) { status in
                    cell(status)
                }
            }
        }
    }

    /// 一格：印章、名稱、條件、拿到那天或走了幾成。條件不截斷。
    private func cell(_ status: AchievementStatus) -> some View {
        let isNew = achievements.isNew(status)
        return Button {
            picked = status
        } label: {
            VStack(spacing: RencanLayout.itemSpacing) {
                AchievementSeal(status: status, size: Metrics.sealSize)
                    .stickerIdleFloat(isActive: status.isEarned, seed: status.achievement.code)
                Text(AchievementText.shownName(status))
                    .font(RencanType.termBody)
                    .foregroundStyle(Color.rencan.textPrimary)
                Text(AchievementText.shownCondition(status))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                Text(AchievementText.progressLine(status, today: digest.today))
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.strong)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Metrics.cellPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
            .overlay(alignment: .topTrailing) {
                if isNew {
                    AchievementNewTag()
                        .padding(RencanLayout.itemSpacing)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AchievementText.spoken(status, today: digest.today, isNew: isNew))
        .accessibilityIdentifier("achievement-" + status.achievement.code)
    }
}
