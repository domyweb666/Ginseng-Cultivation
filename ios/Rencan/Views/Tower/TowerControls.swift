import RencanCore
import SwiftUI

/// 戰場下面那一塊的版面常數，照介面稿。
private enum Metrics {
    static let margin: CGFloat = 16
    static let ringSize: CGFloat = 62
    static let ringWidth: CGFloat = 4
    static let coreSize: CGFloat = 52
    static let glyphSize: CGFloat = 26
    static let trackOpacity: Double = 0.55
    /// 妖怪怕的那一招外面多一圈
    static let hotGap: CGFloat = 4
    static let hotWidth: CGFloat = 2
    static let captionGap: CGFloat = 4
    static let ringTurn: Double = -90
    static let retryShadow: CGFloat = 6
}

/// 戰場下面那一塊：四招（冷卻圈自己轉、時間到自己放）、每秒打掉多少、升招式與記修煉兩顆鈕。
/// 四招點了打開升招式清單，不用點也會自己放。
struct TowerControls: View {
    let battle: TowerBattle
    let force: TowerForce
    let skills: [TowerSkill]
    /// 那一排現在輪到哪一門
    let currentMove: (MoveGroup) -> Move?
    let isPlaying: Bool
    let onList: () -> Void
    let onLog: () -> Void

    var body: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            HStack(spacing: 0) {
                ForEach(skills, id: \.group) { skill in
                    skillButton(skill)
                        .frame(maxWidth: .infinity)
                }
            }
            perSecond
            HStack(spacing: RencanLayout.groupSpacing) {
                Button(TowerText.upgradeButton, action: onList)
                    .buttonStyle(TowerPlateButtonStyle(isPrimary: false))
                    .accessibilityIdentifier("tower-list-button")
                Button(TowerText.logButton, action: onLog)
                    .buttonStyle(TowerPlateButtonStyle(isPrimary: true))
                    .accessibilityIdentifier("tower-log-button")
            }
        }
        .padding(.horizontal, Metrics.margin)
    }

    private var perSecond: some View {
        HStack(alignment: .firstTextBaseline, spacing: RencanLayout.itemSpacing) {
            Text(TowerText.perSecondCaption)
                .font(RencanType.subheadline)
            Text(TowerText.number(force.damagePerSecond(against: battle.target.weakness)))
                .font(RencanType.towerPerSecond)
        }
        .foregroundStyle(Color.rencan.towerInk)
        .lineLimit(1)
        .minimumScaleFactor(RencanLayout.minimumTextScale)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("tower-per-second")
    }

    private func skillButton(_ skill: TowerSkill) -> some View {
        let current = currentMove(skill.group)
        let isTrained = current != nil
        let isHot = isTrained && battle.target.weakness == skill.group
        return Button(action: onList) {
            VStack(spacing: Metrics.captionGap) {
                TowerSkillBadge(
                    group: skill.group, move: current, size: Metrics.coreSize,
                    glyphSize: Metrics.glyphSize
                )
                    .frame(width: Metrics.ringSize, height: Metrics.ringSize)
                    .background {
                        if isTrained {
                            ring(battle.cooldownFraction(skill.group))
                        }
                    }
                    .overlay {
                        if isHot {
                            Circle()
                                .strokeBorder(Color.rencan.towerInk, lineWidth: Metrics.hotWidth)
                                .padding(-Metrics.hotGap)
                        }
                    }
                Text(isTrained ? TowerText.level(skill.level) : TowerText.untrained)
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.towerInk)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(TowerText.skillSpoken(skill, current: current))
        .accessibilityIdentifier("tower-skill-" + skill.group.rawValue)
    }

    private func ring(_ share: Double) -> some View {
        ZStack {
            Circle()
                .stroke(
                    Color.rencan.towerPlate.opacity(Metrics.trackOpacity),
                    lineWidth: Metrics.ringWidth
                )
            Circle()
                .trim(from: 0, to: share)
                .stroke(Color.rencan.bright, lineWidth: Metrics.ringWidth)
                .rotationEffect(.degrees(Metrics.ringTurn))
                .animation(
                    isPlaying && share > 0 ? .linear(duration: TowerTables.beatSeconds) : nil,
                    value: share
                )
        }
        .padding(Metrics.ringWidth / 2)
    }
}

/// 一招的圓形標記：底色照哪一排，上面一個楷體字；還沒練的是灰的。
struct TowerSkillBadge: View {
    let group: MoveGroup
    /// 沒練過是 nil
    let move: Move?
    let size: CGFloat
    let glyphSize: CGFloat

    var body: some View {
        Circle()
            .fill(
                move == nil ? Color.rencan.towerSkillLocked : Color.rencan.towerSkill(group)
            )
            .frame(width: size, height: size)
            .overlay {
                Text(TowerText.glyph(group, move: move))
                    .font(RencanType.towerGlyph(glyphSize))
                    .foregroundStyle(Color.rencan.towerInk)
            }
            .accessibilityHidden(true)
    }
}

/// 戰場上的兩種大按鈕：奶油底（升招式）、金棕底（記修煉）。
struct TowerPlateButtonStyle: ButtonStyle {
    let isPrimary: Bool
    private static let pressedScale: CGFloat = 0.96
    private static let pressSeconds: Double = 0.15

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RencanType.headline)
            .foregroundStyle(isPrimary ? Color.rencan.towerInk : Color.rencan.cardText)
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.buttonHeight)
            .background(
                isPrimary ? Color.rencan.cardTitle : Color.rencan.cardBase,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .scaleEffect(configuration.isPressed ? Self.pressedScale : 1)
            .animation(.snappy(duration: Self.pressSeconds), value: configuration.isPressed)
    }
}

/// 紅色的「再打一次關主」，輸過才有。
struct TowerRetryButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(TowerText.retryBoss)
                .font(RencanType.headline)
                .foregroundStyle(Color.rencan.towerInk)
                .lineLimit(1)
                .padding(.horizontal, RencanLayout.sectionSpacing)
                .frame(minHeight: RencanLayout.secondaryButtonHeight)
                .background(
                    Color.rencan.towerHealthBottom,
                    in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
                )
                .shadow(
                    color: Color.rencan.shadow.opacity(RencanLayout.floatingShadowOpacity),
                    radius: Metrics.retryShadow
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tower-retry-boss")
    }
}
