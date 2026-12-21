import RencanCore
import SwiftUI

/// 升招式清單的版面常數，照介面稿。
private enum Metrics {
    static let cornerRadius: CGFloat = 28
    static let badgeSize: CGFloat = 46
    static let glyphSize: CGFloat = 22
    static let buttonWidth: CGFloat = 104
    static let lineSpacing: CGFloat = 2
    /// 最多佔螢幕多高；再多就在裡面捲，戰場才不會被擠掉
    static let maximumRowsRatio: CGFloat = 0.38
    /// 還沒量到之前先當作這麼高（四列加一行說明）
    static let guessedRowsHeight: CGFloat = 280
}

/// 升招式清單：從下面拉出來，戰場往上縮、照樣在打。四排各一列，自動帶等級最高的那一門，
/// 花靈石升一級；到頂了要真的練到下一階，沒練過的去記一筆。
struct TowerSkillList: View {
    let skills: [TowerSkill]
    let force: TowerForce
    let screenHeight: CGFloat
    let bottomInset: CGFloat
    let onUpgrade: (MoveGroup) -> Void
    let onLog: () -> Void
    let onClose: () -> Void
    @State private var rowsHeight = Metrics.guessedRowsHeight

    var body: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            header
            ScrollView {
                rows
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        rowsHeight = height
                    }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(rowsHeight, screenHeight * Metrics.maximumRowsRatio))
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.groupSpacing)
        .padding(.bottom, bottomInset + RencanLayout.groupSpacing)
        .frame(maxWidth: .infinity)
        .background(
            Color.rencan.canvas,
            in: UnevenRoundedRectangle(
                topLeadingRadius: Metrics.cornerRadius, topTrailingRadius: Metrics.cornerRadius
            )
        )
        .foregroundStyle(Color.rencan.textPrimary)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tower-list")
    }

    private var header: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Text(TowerText.listTitle(force))
                .font(RencanType.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("tower-list-title")
            Spacer(minLength: 0)
            Button(TowerText.collapse, action: onClose)
                .font(RencanType.callout)
                .foregroundStyle(Color.rencan.strong)
                .frame(minWidth: RencanLayout.tapTarget, minHeight: RencanLayout.tapTarget)
                .contentShape(Rectangle())
                .accessibilityIdentifier("tower-list-close")
        }
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
            ForEach(skills, id: \.group) { skill in
                row(skill)
            }
            Text(TowerText.listFootnote)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func row(_ skill: TowerSkill) -> some View {
        HStack(spacing: RencanLayout.groupSpacing) {
            TowerSkillBadge(
                group: skill.group, move: skill.move, size: Metrics.badgeSize,
                glyphSize: Metrics.glyphSize
            )
            VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                Text(TowerText.skillTitle(skill))
                    .font(RencanType.termBody)
                Text(TowerText.skillDetail(skill))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                if let rotation = TowerText.rotation(skill) {
                    Text(rotation)
                        .font(RencanType.footnote)
                        .foregroundStyle(Color.rencan.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            upgradeButton(skill)
        }
    }

    private func upgradeButton(_ skill: TowerSkill) -> some View {
        let lines = TowerText.upgradeLines(skill.upgrade)
        let isEnabled = isEnabled(skill.upgrade)
        return Button {
            if skill.upgrade == .untrained {
                onLog()
            } else {
                onUpgrade(skill.group)
            }
        } label: {
            VStack(spacing: 0) {
                Text(lines.title)
                    .font(RencanType.callout)
                if let detail = lines.detail {
                    Text(detail)
                        .font(RencanType.caption)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .foregroundStyle(isEnabled ? Color.rencan.onAccent : Color.rencan.textSecondary)
            .padding(.horizontal, RencanLayout.itemSpacing)
            .frame(width: Metrics.buttonWidth)
            .frame(minHeight: RencanLayout.secondaryButtonHeight)
            .background(
                isEnabled ? Color.rencan.accent : Color.rencan.surfaceMuted,
                in: RoundedRectangle(cornerRadius: RencanLayout.fieldCornerRadius)
            )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(TowerText.skillTitle(skill) + "，" + lines.title + (lines.detail ?? ""))
        .accessibilityIdentifier("tower-upgrade-" + skill.group.rawValue)
    }

    private func isEnabled(_ upgrade: TowerSkill.Upgrade) -> Bool {
        switch upgrade {
        case .ready, .untrained:
            return true
        case .short, .needsStage, .full:
            return false
        }
    }
}
