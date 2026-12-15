import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 大標上面留多少：照開發準則 3-46 的 pageTop，跟分析頁一樣是 40（設定頁還是 44）。
    static let pageTopInset: CGFloat = 40
    /// 標題比卡片邊再縮進一點，跟設定頁、分析頁一樣
    static let titleInset: CGFloat = 4
    /// 推拉比例條：最多那邊畫滿
    static let fullPercent: Double = 100
}

/// 週報（分頁列「週報」那一頁，2026-12-15 多米選設計 A）：一行週次、一句大字結論，下面照這週練了多少分三種
/// （full 三格數字＋這週發現＋下週一件事、short 一張數字卡＋下週一件事、comeback 每門先做多少＋記一筆）。
/// 算法全在 RencanCore 的 WeeklyReporter，字在 WeeklyReportText，這裡只排版。
/// 不寫修為數字（多米說過分析頁不寫修為），境界只放名字與白話那一句。
struct WeeklyReportView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let digest: Digest

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
                content
            }
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.bottom, RencanLayout.sectionSpacing)
        }
        .accessibilityIdentifier("weekly-report")
    }

    /// 算不出來（某一筆日期壞了）時照實顯示錯誤訊息，不讓整頁空白。
    private var reportResult: Result<WeeklyReport?, Error> {
        Result {
            try WeeklyReporter.report(
                lifts: digest.lifts, measurements: digest.measurements, today: digest.today
            )
        }
    }

    @ViewBuilder private var content: some View {
        switch reportResult {
        case .success(let report?):
            header(report)
            reportBody(report)
            if report.kind != .comeback, let realm = digest.realm?.standing.realm {
                realmRow(realm)
            }
        case .success(.none):
            message(WeeklyReportText.empty)
        case .failure(let error):
            message(RencanError.message(for: error))
        }
    }

    @ViewBuilder
    private func reportBody(_ report: WeeklyReport) -> some View {
        if report.kind == .comeback {
            comebackSection(report)
        } else {
            VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                if report.kind == .full {
                    statRow(report)
                    findingCard(report.finding)
                } else {
                    shortCard(report)
                }
                if let step = report.nextStep {
                    nextStepCard(step)
                }
            }
        }
    }

    /// 小字週次，下面一句大字結論（兩行內）。結論就是這一頁的標題。
    private func header(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(WeeklyReportText.weekLine(report, today: digest.today))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .accessibilityLabel(WeeklyReportText.weekSpoken(report, today: digest.today))
            Text(WeeklyReportText.headline(report))
                .font(RencanType.sectTitle)
                .foregroundStyle(Color.rencan.textPrimary)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, Metrics.titleInset)
        .padding(.top, Metrics.pageTopInset)
    }

    /// 新手還沒有任何修煉，或資料算不出來：大標「週報」加一句話。
    private func message(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(WeeklyReportText.pageTitle)
                .font(RencanType.pageTitle)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.textSecondary)
        }
        .padding(.horizontal, Metrics.titleInset)
        .padding(.top, Metrics.pageTopInset)
    }

    /// 三格一排，三格一樣高。
    private func statRow(_ report: WeeklyReport) -> some View {
        let layout = rowLayout(alignment: .top, spacing: RencanLayout.itemSpacing)
        return layout {
            statTile(
                value: String(report.trainDays), unit: WeeklyReportText.dayUnit,
                caption: WeeklyReportText.trainDaysCaption,
                note: WeeklyReportText.previousDays(report)
            )
            statTile(
                value: String(report.moveCount), unit: WeeklyReportText.moveUnit,
                caption: WeeklyReportText.moveCountCaption, note: nil
            )
            gainTile(report.topGain)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 平常左右排；字放到很大時改成上下疊，數字不會被擠到一字一行。
    private func rowLayout(alignment: VerticalAlignment, spacing: CGFloat) -> AnyLayout {
        guard dynamicTypeSize.isAccessibilitySize else {
            return AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        }
        return AnyLayout(VStackLayout(alignment: .leading, spacing: RencanLayout.itemSpacing))
    }

    private func gainTile(_ gain: WeeklyGain?) -> some View {
        guard let gain else {
            return statTile(
                value: WeeklyReportText.noGainValue, unit: "",
                caption: WeeklyReportText.noGainCaption, note: nil
            )
        }
        return statTile(
            value: WeeklyReportText.gainValue(gain), unit: WeeklyReportText.kgUnit,
            caption: WeeklyReportText.gainCaption(gain), note: WeeklyReportText.gainRange(gain),
            valueColor: gainColor
        )
    }

    /// 一格白底小卡：大數字加單位，下面說明，有副行再一行小字。旁白整格唸成一句。
    private func statTile(
        value: String, unit: String, caption: String, note: String?,
        valueColor: Color = Color.rencan.textPrimary
    ) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.barGap) {
            HStack(alignment: .firstTextBaseline, spacing: RencanLayout.barGap) {
                Text(value)
                    .font(RencanType.statNumber)
                Text(unit)
                    .font(RencanType.footnote.weight(.semibold))
            }
            .foregroundStyle(valueColor)
            Text(caption)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
            if let note {
                Text(note)
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .rencanCard(
            verticalPadding: RencanLayout.panelPadding,
            horizontalPadding: RencanLayout.panelPadding
        )
        .accessibilityElement(children: .combine)
    }

    /// 進步的數字用綠：淺色用功法類的橄欖綠，深色用慶祝粒子的翠綠。
    /// 翠綠在白卡上對比只有 2.7，橄欖綠在深色卡上也只有 2.6，所以照深淺色各挑對比夠的那個。
    private var gainColor: Color {
        colorScheme == .dark ? Color.rencan.sparkJade : Color.rencan.achievement(.gong)
    }

    /// 「這週發現」白卡：小標、粗體一句、一句說明；破紀錄的列出每一門，推拉不平均的多畫兩條比例。
    private func findingCard(_ finding: WeeklyFinding) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(WeeklyReportText.findingTitle)
                .font(RencanType.caption)
                .foregroundStyle(Color.rencan.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Text(WeeklyReportText.findingLead(finding))
                .font(RencanType.headline)
            if let detail = WeeklyReportText.findingDetail(finding, today: digest.today) {
                Text(detail)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            findingExtra(finding)
        }
        .rencanCard()
    }

    @ViewBuilder
    private func findingExtra(_ finding: WeeklyFinding) -> some View {
        switch finding {
        case .records(let gains):
            ForEach(gains.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: RencanLayout.groupSpacing) {
                    Text(gains[index].move.name)
                        .font(RencanType.subheadline)
                    Spacer(minLength: 0)
                    Text(WeeklyReportText.gainLine(gains[index]))
                        .font(RencanType.subheadline.weight(.semibold))
                        .foregroundStyle(gainColor)
                }
                .accessibilityElement(children: .combine)
            }
        case .unbalanced(let push, let pull):
            balanceBars(push: push, pull: pull)
        case .untouched, .steady:
            EmptyView()
        }
    }

    /// 推、拉兩條，記得多的那邊畫滿。筆數上面那句已經寫了，旁白不重唸。
    private func balanceBars(push: Int, pull: Int) -> some View {
        let most = max(push, pull, 1)
        return VStack(spacing: RencanLayout.itemSpacing) {
            balanceRow(MoveGroup.push.rawValue, count: push, most: most)
            balanceRow(MoveGroup.pull.rawValue, count: pull, most: most)
        }
        .padding(.top, RencanLayout.barGap)
        .accessibilityHidden(true)
    }

    private func balanceRow(_ label: String, count: Int, most: Int) -> some View {
        HStack(spacing: RencanLayout.groupSpacing) {
            Text(label)
                .font(RencanType.subheadline)
            ProgressBar(
                percent: Double(count) / Double(most) * Metrics.fullPercent,
                fillColor: Color.rencan.strong
            )
            Text(String(count))
                .font(RencanType.subheadline.monospacedDigit())
                .foregroundStyle(Color.rencan.textSecondary)
        }
    }

    /// 「下週一件事」淺金底卡。
    private func nextStepCard(_ step: WeeklyNextStep) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(WeeklyReportText.nextStepTitle)
                .font(RencanType.caption)
                .foregroundStyle(Color.rencan.strong)
                .accessibilityAddTraits(.isHeader)
            Text(WeeklyReportText.nextStep(step))
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.textPrimary)
        }
        .padding(RencanLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.rencan.soft, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }
}

// 只練一兩天、整週沒練、境界那一列（拆成 extension 讓型別本體不超過 SwiftLint 的長度上限）。
extension WeeklyReportView {
    /// 一張白卡：大數字「n 天」，旁邊一句話。
    private func shortCard(_ report: WeeklyReport) -> some View {
        let layout = rowLayout(alignment: .center, spacing: RencanLayout.cardPadding)
        return layout {
            VStack(alignment: .leading, spacing: RencanLayout.barGap) {
                HStack(alignment: .firstTextBaseline, spacing: RencanLayout.barGap) {
                    Text(String(report.trainDays))
                        .font(RencanType.bigNumber)
                    Text(WeeklyReportText.dayUnit)
                        .font(RencanType.headline)
                }
                Text(WeeklyReportText.trainDaysCaption)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .accessibilityElement(children: .combine)
            if let note = WeeklyReportText.shortNote(report) {
                Text(note)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .rencanCard()
    }

    /// 整週沒練：一段話、每門上次與先做多少、記一筆、出關的提示。
    private func comebackSection(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
            Text(WeeklyReportText.comebackIntro(report, today: digest.today))
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.textSecondary)
                .padding(.horizontal, Metrics.titleInset)
            if !report.comeback.isEmpty {
                comebackList(report.comeback)
            }
            Button(WeeklyReportText.logButton) {
                flow.sheet = .liftForm
            }
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("weekly-log")
            Text(WeeklyReportText.returnHint)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private func comebackList(_ items: [ComebackItem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                if index > 0 {
                    RowDivider()
                }
                comebackRow(items[index])
            }
        }
        .rencanCard(verticalPadding: RencanLayout.itemSpacing)
    }

    /// 一門一列：左功法、中上次、右先做多少。三欄排不下（字放大）就改成上下三行。
    private func comebackRow(_ item: ComebackItem) -> some View {
        let name = Text(item.move.name)
            .font(RencanType.termBody)
            .foregroundStyle(Color.rencan.textPrimary)
        let last = Text(WeeklyReportText.comebackLast(item))
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
        let suggest = Text(WeeklyReportText.comebackSuggest(item))
            .font(RencanType.subheadline.weight(.semibold))
            .foregroundStyle(Color.rencan.strong)
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: RencanLayout.groupSpacing) {
                name
                Spacer(minLength: 0)
                last
                suggest
            }
            VStack(alignment: .leading, spacing: RencanLayout.barGap) {
                name
                last
                suggest
            }
        }
        .frame(maxWidth: .infinity, minHeight: RencanLayout.rowHeight, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WeeklyReportText.comebackSpoken(item))
    }

    /// 最下面一列：境界名與白話那一句，點了回境界頁。
    private func realmRow(_ realm: Realm) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: RencanLayout.fadeSeconds)) {
                flow.page = .realm
            }
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                Text(realm.name)
                    .font(RencanType.termBody)
                    .foregroundStyle(Color.rencan.strong)
                Text(realm.plainNote)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .frame(minHeight: RencanLayout.rowHeight)
            .rencanCard(verticalPadding: RencanLayout.itemSpacing)
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(WeeklyReportText.realmSpoken(realm))
        .accessibilityHint(WeeklyReportText.realmHint)
        .accessibilityIdentifier("weekly-realm")
    }
}
