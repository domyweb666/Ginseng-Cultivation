import RencanCore
import SwiftUI

/// 這張卡自己的版面常數。
private enum Metrics {
    /// 卡片的左右內距（跟上面的體組成列、下面的週報卡對齊）
    static let horizontalPadding: CGFloat = 16
    /// 一列的上下內距。列沒有固定高度，字放大會跟著長高
    static let rowPadding: CGFloat = 12
    /// 一句話與下面那行小字之間
    static let lineSpacing: CGFloat = 2
    /// 「今天」比卡片邊再縮進一點，跟其他區塊標題一樣
    static let titleInset: CGFloat = 4
    /// 要做的事（去拔、打關主）與箭頭之間
    static let chevronSpacing: CGFloat = 4
    /// 字放到很大時小字最多幾行
    static let largeNoteLines = 2
}

/// 卡片上的三列，由上到下照這個順序。
private enum TodayRow: CaseIterable {
    case ripe
    case charges
    case lifts
}

/// 境界頁的「今天」卡（2026-12-23 多米定案介面重排）：今天有什麼事，最多三列，列與列之間一條細線。
/// 土裡可以拔的（點了去園子）、還沒丟的大招（點了打關主）、今天練了幾門（點了彈出今天的修煉）。
/// 有東西的才放那一列；三列都沒有時 RealmView 整張不放，連「今天」小標也沒有。
/// 數字與判斷是 RencanCore 的 TodaySummary 算的，字在 TodayCardText，這裡只排版。
struct TodayCard: View {
    @Environment(AppFlow.self) private var flow
    let summary: TodaySummary
    /// 打到哪一區哪一層，大招那一列的小字要寫。
    let progress: TowerProgress

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: TodayCardText.title)
                .padding(.horizontal, Metrics.titleInset)
            rows
        }
    }

    private var shownRows: [TodayRow] {
        TodayRow.allCases.filter { row in
            switch row {
            case .ripe:
                return summary.hasRipe
            case .charges:
                return summary.hasCharges
            case .lifts:
                return summary.hasLifts
            }
        }
    }

    /// 一張白卡，裡面一列一件事。
    private var rows: some View {
        let shown = shownRows
        return VStack(spacing: 0) {
            ForEach(shown, id: \.self) { row in
                if row != shown.first {
                    RowDivider()
                }
                line(row)
            }
        }
        .rencanCard(verticalPadding: 0, horizontalPadding: Metrics.horizontalPadding)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("today-card")
    }

    /// 去園子是換頁，跟點分頁列一樣滑過去；打關主與今天的修煉是蓋上來的，系統自己有動畫。
    @ViewBuilder
    private func line(_ row: TodayRow) -> some View {
        switch row {
        case .ripe:
            TodayLine(
                symbol: "leaf.fill", title: TodayCardText.ripeTitle(summary.ripeCount),
                note: TodayCardText.ripeNote(summary), actionTitle: TodayCardText.pull,
                identifier: "today-ripe", action: { withAnimation { flow.openGarden() } }
            )
        case .charges:
            TodayLine(
                symbol: "bolt.fill", title: TodayCardText.chargesTitle(summary.chargeCount),
                note: TodayCardText.chargesNote(summary, progress: progress),
                actionTitle: TodayCardText.fight, identifier: "today-charges",
                action: { flow.openFight() }
            )
        case .lifts:
            TodayLine(
                symbol: "checkmark", title: TodayCardText.liftsTitle(summary.moves.count),
                note: TodayCardText.liftsNote(summary.moves), actionTitle: nil,
                identifier: "today-lifts", action: { flow.sheet = .today }
            )
        }
    }
}

/// 卡片裡的一列：左邊小圖示，中間一句話與一行小字，右邊要做的事與箭頭。整列都按得到。
/// 小字太長就截在一行。字放到很大時小圖示拿掉、要做的事換到字的下面，
/// 那句話才有地方換行，不會被擠成一字一行。
private struct TodayLine: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let symbol: String
    let title: String
    let note: String
    /// 右邊那兩三個字（去拔、打關主）；只有箭頭的是 nil。
    let actionTitle: String?
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RencanLayout.groupSpacing) {
                if !isLarge {
                    icon
                }
                words
                Spacer(minLength: 0)
                trailing
            }
            .padding(.vertical, Metrics.rowPadding)
            .frame(minHeight: RencanLayout.tapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(identifier)
    }

    private var isLarge: Bool { dynamicTypeSize.isAccessibilitySize }

    private var icon: some View {
        Image(systemName: symbol)
            .foregroundStyle(Color.rencan.strong)
            .frame(width: RencanLayout.sourceIconSize, height: RencanLayout.sourceIconSize)
            .background(Color.rencan.soft, in: Circle())
            .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            Text(title)
                .font(RencanType.callout)
                .fixedSize(horizontal: false, vertical: true)
            Text(note)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .lineLimit(isLarge ? Metrics.largeNoteLines : 1)
            if let actionTitle, isLarge {
                actionLabel(actionTitle)
            }
        }
        .multilineTextAlignment(.leading)
    }

    /// 點了往下一層的一律右側箭頭；有寫要做什麼的，箭頭跟那幾個字同一個顏色。
    private var trailing: some View {
        HStack(spacing: Metrics.chevronSpacing) {
            if let actionTitle, !isLarge {
                actionLabel(actionTitle)
                    .fixedSize()
            }
            Image(systemName: "chevron.right")
                .font(RencanType.footnote.weight(.semibold))
                .foregroundStyle(
                    actionTitle == nil ? Color.rencan.textSecondary : Color.rencan.strong
                )
                .accessibilityHidden(true)
        }
    }

    private func actionLabel(_ text: String) -> some View {
        Text(text)
            .font(RencanType.callout)
            .foregroundStyle(Color.rencan.strong)
    }
}
