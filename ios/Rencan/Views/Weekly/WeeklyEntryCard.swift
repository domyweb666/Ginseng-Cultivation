import RencanCore
import SwiftUI

/// 這一張卡自己的版面常數。
private enum Metrics {
    /// 卡片的左右內距（跟上面的體組成列、「今天」卡對齊）與上下內距
    static let horizontalPadding: CGFloat = 16
    static let verticalPadding: CGFloat = 12
    /// 兩行字之間
    static let lineSpacing: CGFloat = 2
    /// 還沒看過的小紅點，跟分頁列的一樣大
    static let badgeSize: CGFloat = 8
}

/// 境界頁上週報的入口卡（2026-12-22 多米定：分頁列那格給遊戲層，週報搬來這裡；
/// 2026-12-23 介面重排拿掉園子開關，這張卡固定留在境界頁，排在「今天」卡下面）：
/// 「週報」與那一週的一句結論，新的一週出來還沒看過，標題旁邊掛小紅點。點了彈出整份週報。
/// 還沒有第一份週報的新手不放這張卡。
struct WeeklyEntryCard: View {
    @Environment(AppFlow.self) private var flow
    @AppStorage(WeeklyReportView.seenKey) private var seenWeekStart = ""
    let digest: Digest

    var body: some View {
        switch WeeklyReportView.report(digest) {
        case .success(let report?):
            card(WeeklyReportText.headline(report), isNew: report.weekStart != seenWeekStart)
        case .success(.none):
            EmptyView()
        case .failure(let error):
            card(RencanError.message(for: error), isNew: false)
        }
    }

    private func card(_ line: String, isNew: Bool) -> some View {
        Button {
            flow.sheet = .weekly
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                    HStack(spacing: RencanLayout.itemSpacing) {
                        Text(WeeklyReportText.pageTitle)
                            .font(RencanType.termBody)
                        if isNew {
                            Circle()
                                .fill(Color.rencan.destructive)
                                .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                        }
                    }
                    Text(line)
                        .font(RencanType.footnote)
                        .foregroundStyle(Color.rencan.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
                    .accessibilityHidden(true)
            }
            .rencanCard(
                verticalPadding: Metrics.verticalPadding,
                horizontalPadding: Metrics.horizontalPadding
            )
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isNew ? "還沒看過" : "")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("realm-weekly-card")
    }
}
