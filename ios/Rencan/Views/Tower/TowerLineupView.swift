import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 卡片的左右內距、一列的最小高度與上下內距（跟「最近修煉」同一組數字）
    static let cardInset: CGFloat = 16
    static let rowMinHeight: CGFloat = 60
    static let rowVerticalPadding: CGFloat = 10
    /// 一列裡兩行字之間
    static let lineSpacing: CGFloat = 2
    /// 「會遇到」那張表右邊兩欄的寬度：怕哪排、快不快
    static let weaknessWidth: CGFloat = 64
    static let paceWidth: CGFloat = 48
}

/// 配招式（疊在爬塔主畫面上，2026-12-20，照畫板 V2RencanMoves）：四排各帶一招上陣，
/// 等級就是那門功法真的練到的等級；一排練過兩門以上才有「換招」。下面是這一區會遇到的三種妖怪、
/// 各怕哪一排、照現在帶的招打得快不快，最下面一句話說哪一排偏慢。
/// 帶哪一招由 TowerLoadout 決定（沒選就帶等級最高的），快不快由 TowerReporter.matchups 算，這裡只排版。
struct TowerLineupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TowerCenter.self) private var towers
    let digest: Digest

    var body: some View {
        VStack(spacing: 0) {
            TowerPanelHeader(title: TowerText.lineupButton)
            ScrollView {
                VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                    Text(TowerText.lineupIntro)
                        .font(RencanType.subheadline)
                        .foregroundStyle(Color.rencan.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    rows
                    matchupCard
                    Text(note)
                        .font(RencanType.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(HintPanel())
                        .accessibilityIdentifier("tower-lineup-note")
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
            Button(TowerText.lineupDone) {
                dismiss()
            }
            .buttonStyle(RencanPrimaryButtonStyle())
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.vertical, RencanLayout.groupSpacing)
            .accessibilityIdentifier("tower-lineup-done")
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private var power: TowerPower {
        TowerPower(digest: digest, loadout: towers.loadout)
    }

    private var matchups: [TowerMatchup] {
        TowerReporter.matchups(zone: towers.progress.zone, power: power)
    }

    /// 這一排帶上陣的那一招；一門都沒練過是 nil。
    private func carried(_ group: MoveGroup) -> MoveCard? {
        towers.loadout.card(for: group, in: digest.moveCards)
    }

    /// 這一排練過的功法，換招的選單列這些。
    private func options(_ group: MoveGroup) -> [MoveCard] {
        digest.moveCards.filter { $0.move.group == group && $0.hasRecords }
    }

    /// 最下面那一句：第一種打得偏慢的妖怪，牠怕的那一排是還沒練過還是還沒入門。
    private var note: String {
        let slow = matchups.first { $0.pace == .slow }
        let isUntrained = slow.map { carried($0.monster.weakness) == nil } ?? false
        return TowerText.lineupNote(slow: slow, isUntrained: isUntrained)
    }

    /// 四排一張卡，一排一列。
    private var rows: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(MoveGroup.allCases.enumerated()), id: \.element) { index, group in
                if index > 0 {
                    RowDivider()
                }
                row(group)
            }
        }
        .padding(.horizontal, Metrics.cardInset)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    private func row(_ group: MoveGroup) -> some View {
        let choices = options(group)
        return HStack(spacing: RencanLayout.groupSpacing) {
            VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                Text(TowerText.rowCaption(group))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                Text(TowerText.rowMove(carried(group)))
                    .font(RencanType.termBody)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if choices.count > 1 {
                swapMenu(group, choices: choices)
            }
        }
        .padding(.vertical, Metrics.rowVerticalPadding)
        .frame(minHeight: Metrics.rowMinHeight)
    }

    private func swapMenu(_ group: MoveGroup, choices: [MoveCard]) -> some View {
        Menu {
            ForEach(choices, id: \.move.key) { choice in
                Button(TowerText.rowMove(choice)) {
                    towers.choose(move: choice.move)
                }
            }
        } label: {
            Text(TowerText.swap)
                .font(RencanType.callout)
                .foregroundStyle(Color.rencan.strong)
                .frame(minWidth: RencanLayout.tapTarget, minHeight: RencanLayout.tapTarget)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(TowerText.swapSpoken(group))
        .accessibilityIdentifier("tower-swap-" + group.rawValue)
    }

    /// 這一區會遇到的三種妖怪：名字、怕哪一排、打得快不快。
    private var matchupCard: some View {
        VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
            Text(TowerText.meets(TowerReporter.scene(towers.progress, power: power).zone))
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(matchups, id: \.monster.code) { matchup in
                matchupRow(matchup)
            }
        }
        .rencanCard()
    }

    private func matchupRow(_ matchup: TowerMatchup) -> some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Text(matchup.monster.name)
                .font(RencanType.body)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(TowerText.weakness(matchup.monster.weakness))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .frame(width: Metrics.weaknessWidth, alignment: .leading)
            Text(TowerText.pace(matchup.pace))
                .font(RencanType.callout)
                .foregroundStyle(paceColor(matchup.pace))
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .frame(width: Metrics.paceWidth, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
    }

    /// 快的用產品色的字，普通用一般字，偏慢用灰字（不用紅字：帶錯招不是做錯事）。
    private func paceColor(_ pace: TowerPace) -> Color {
        switch pace {
        case .fast, .smooth:
            return Color.rencan.strong
        case .steady:
            return Color.rencan.textPrimary
        case .slow:
            return Color.rencan.textSecondary
        }
    }
}
