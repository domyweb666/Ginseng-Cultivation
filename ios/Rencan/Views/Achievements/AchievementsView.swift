import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 區塊標題比格子邊再縮進一點
    static let titleInset: CGFloat = 4
    /// 格子的上下、左右內距，格子裡貼紙和字之間
    static let cellTopPadding: CGFloat = 12
    static let cellBottomPadding: CGFloat = 14
    static let cellHorizontalPadding: CGFloat = 10
    static let cellSpacing: CGFloat = 4
    /// 格子的圓角（照豆鍵的大圓角）
    static let cellCornerRadius: CGFloat = 24
    /// 最上面拿到幾張的大數字
    static let scoreSize: CGFloat = 64
    /// 格子裡的貼紙
    static let stickerSize: CGFloat = 116
}

/// 所有成就（從設定頁入口卡彈出來，2026-12-13 照豆鍵的成就頁）：深棕底、奶油字，
/// 最上面大大的「拿到幾張／總共幾張」，下面一類一區、兩欄貼紙格子；字放到很大時改一欄。
/// 沒拿到的是剪影加進度環，秘密的是問號。點一格看那張的詳情。
struct AchievementsView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize = Metrics.scoreSize
    @ScaledMetric(relativeTo: .body) private var stickerSize = Metrics.stickerSize
    let digest: Digest
    /// 點開詳情的那一張
    @State private var picked: AchievementStatus?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .padding(.bottom, RencanLayout.sectionSpacing)
            }
        }
        .background(Color.rencan.achievementBackground.ignoresSafeArea())
        .presentationDetents([.large])
        .sheet(item: $picked) { status in
            AchievementDetailView(code: status.achievement.code, digest: digest)
        }
    }

    /// 左上「關閉」，深色底上用奶油色（其他表單的 SheetHeader 是淺底金棕字）。
    private var header: some View {
        HStack {
            Button(AchievementText.close) {
                flow.sheet = nil
            }
            .font(RencanType.body)
            .foregroundStyle(Color.rencan.achievementCream)
            .frame(minHeight: RencanLayout.tapTarget)
            Spacer()
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.sectionSpacing)
    }

    private var reportResult: Result<AchievementReport, Error> {
        Result { try achievements.report(for: digest, revision: store.revision) }
    }

    @ViewBuilder private var content: some View {
        switch reportResult {
        case .success(let report):
            VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
                score(report)
                ForEach(AchievementCategory.allCases, id: \.self) { category in
                    section(category, statuses: report.statuses(in: category))
                }
            }
        case .failure(let error):
            Text(RencanError.message(for: error))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.achievementCreamSecondary)
        }
    }

    /// 「成就」標題，下面大數字「5」加小字「／30 張」。旁白唸「已拿到 5／30 張」。
    private func score(_ report: AchievementReport) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.barGap) {
            Text(AchievementText.title)
                .font(RencanType.pageTitle)
                .foregroundStyle(Color.rencan.achievementCream)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: RencanLayout.itemSpacing) {
                Text(verbatim: "\(report.earnedCount)")
                    .font(.system(size: scoreSize, weight: .bold).monospacedDigit())
                    .foregroundStyle(Color.rencan.achievementCream)
                Text(verbatim: "／\(report.total) 張")
                    .font(RencanType.title2)
                    .foregroundStyle(Color.rencan.achievementCreamSecondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(AchievementText.score(report))
            .accessibilityIdentifier("achievements-score")
        }
        .padding(.horizontal, Metrics.titleInset)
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
        return VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(category.title)
                    .font(RencanType.term)
                    .foregroundStyle(Color.rencan.achievementCream)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(verbatim: "\(earned)／\(statuses.count)")
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.achievementCreamSecondary)
            }
            .padding(.horizontal, Metrics.titleInset)
            LazyVGrid(columns: columns, spacing: RencanLayout.groupSpacing) {
                ForEach(statuses) { status in
                    cell(status)
                }
            }
        }
    }

    /// 一格：大貼紙、名稱、條件。條件不截斷，同一排兩格一樣高。
    private func cell(_ status: AchievementStatus) -> some View {
        let isNew = achievements.isNew(status)
        let shape = RoundedRectangle(cornerRadius: Metrics.cellCornerRadius)
        return Button {
            picked = status
        } label: {
            VStack(spacing: Metrics.cellSpacing) {
                AchievementSeal(status: status, size: stickerSize)
                    .padding(.bottom, Metrics.cellSpacing)
                Text(AchievementText.shownName(status))
                    .font(RencanType.termBody)
                    .foregroundStyle(
                        status.isEarned
                            ? Color.rencan.achievementCream : Color.rencan.achievementCreamSecondary
                    )
                Text(AchievementText.shownCondition(status))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.achievementCreamSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Metrics.cellHorizontalPadding)
            .padding(.top, Metrics.cellTopPadding)
            .padding(.bottom, Metrics.cellBottomPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.rencan.achievementCard, in: shape)
            .overlay(alignment: .topTrailing) {
                if isNew {
                    AchievementNewTag()
                        .padding(RencanLayout.itemSpacing)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(AchievementPressStyle())
        .accessibilityLabel(AchievementText.spoken(status, today: digest.today, isNew: isNew))
        .accessibilityIdentifier("achievement-" + status.achievement.code)
    }
}
