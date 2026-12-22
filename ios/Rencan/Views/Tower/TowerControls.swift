import RencanCore
import SwiftUI

/// 戰場下面那一塊的版面常數，照網頁稿。
private enum Metrics {
    static let margin: CGFloat = 16
    static let circleSize: CGFloat = 76
    static let circleLine: CGFloat = 4
    static let glyphSize: CGFloat = 36
    /// 關主怕的那一排外面多一圈淡金色
    static let hotWidth: CGFloat = 4
    static let hotOpacity: Double = 0.4
    /// 右上角的發數
    static let badgeSize: CGFloat = 30
    static let badgeInset: CGFloat = 6
    static let badgeOffset = CGSize(width: 7, height: -7)
    /// 按下去往下沉多少；底下那片影子
    static let pressDepth: CGFloat = 4
    static let shadowOpacity: Double = 0.35
    static let captionGap: CGFloat = 8
    static let emptyGlyphOpacity: Double = 0.7
    static let pressSeconds: Double = 0.1
    static let badgeSeconds: Double = 0.2
}

/// 戰場下面那一塊：一行提示、四顆圓鈕（腿、推、拉、居家，按一下丟一發大招）、去睡覺與記修煉。
struct TowerControls: View {
    let slots: [TowerSlot]
    let tip: String
    let onThrow: (MoveGroup) -> Void
    let onSleep: () -> Void
    let onLog: () -> Void

    private var hasCharge: Bool { slots.contains { $0.count >= 1 } }

    var body: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            // 沒有提示時留一個空格，圓鈕才不會上下跳
            Text(tip.isEmpty ? " " : tip)
                .font(RencanType.callout)
                .foregroundStyle(Color.rencan.towerInk)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .accessibilityHidden(tip.isEmpty)
                .accessibilityIdentifier("tower-tip")
            HStack(alignment: .top, spacing: 0) {
                ForEach(slots, id: \.group) { slot in
                    slotButton(slot)
                        .frame(maxWidth: .infinity)
                }
            }
            // 大招丟完了，下一步就是去睡覺，換它變主要的那一顆
            HStack(spacing: RencanLayout.groupSpacing) {
                Button(TowerText.sleepButton, action: onSleep)
                    .buttonStyle(TowerPlateButtonStyle(isPrimary: !hasCharge))
                    .accessibilityIdentifier("tower-sleep")
                Button(TowerText.logButton, action: onLog)
                    .buttonStyle(TowerPlateButtonStyle(isPrimary: hasCharge))
                    .accessibilityIdentifier("tower-log-button")
            }
        }
        .padding(.horizontal, Metrics.margin)
    }

    private func slotButton(_ slot: TowerSlot) -> some View {
        Button {
            onThrow(slot.group)
        } label: {
            Text(TowerText.caption(slot))
                .font(RencanType.caption)
                .foregroundStyle(Color.rencan.towerInk)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                // 高度不讓：小螢幕上字才不會先被縮小
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(TowerSlotButtonStyle(slot: slot))
        .disabled(slot.next == nil)
        .accessibilityLabel(TowerText.slotSpoken(slot))
        .accessibilityIdentifier("tower-slot-" + slot.group.rawValue)
    }
}

/// 一排大招的圓鈕：底色照哪一排，上面一個楷體字是接下來丟的那一門，右上角還有幾發。
/// 沒有大招的是灰的。按下去整顆往下沉一點。
private struct TowerSlotButtonStyle: ButtonStyle {
    let slot: TowerSlot

    /// 關主怕這一排
    private var isHot: Bool { slot.isWeakness }
    private var hasCharge: Bool { slot.next != nil }

    func makeBody(configuration: Configuration) -> some View {
        let depth = configuration.isPressed ? Metrics.pressDepth : 0
        return VStack(spacing: Metrics.captionGap) {
            circle
                .offset(y: depth)
                .background {
                    if hasCharge {
                        Circle()
                            .fill(Color.rencan.shadow.opacity(Metrics.shadowOpacity))
                            .offset(y: Metrics.pressDepth)
                    }
                }
                .animation(.snappy(duration: Metrics.pressSeconds), value: depth)
            configuration.label
        }
        .contentShape(Rectangle())
    }

    private var circle: some View {
        Text(TowerText.glyph(slot.group, move: slot.next))
            .font(RencanType.towerGlyph(Metrics.glyphSize))
            .foregroundStyle(Color.rencan.towerInk)
            .opacity(hasCharge ? 1 : Metrics.emptyGlyphOpacity)
            .frame(width: Metrics.circleSize, height: Metrics.circleSize)
            .background(
                hasCharge
                    ? Color.rencan.towerSkill(slot.group) : Color.rencan.towerSkillLocked,
                in: Circle()
            )
            .overlay(Circle().strokeBorder(edge, lineWidth: Metrics.circleLine))
            .overlay {
                if isHot, hasCharge {
                    Circle()
                        .strokeBorder(
                            Color.rencan.towerCrit.opacity(Metrics.hotOpacity),
                            lineWidth: Metrics.hotWidth
                        )
                        .padding(-Metrics.hotWidth)
                }
            }
            .overlay(alignment: .topTrailing) {
                if hasCharge {
                    badge
                }
            }
    }

    private var edge: Color {
        guard hasCharge else { return Color.rencan.towerInk.opacity(Metrics.shadowOpacity) }
        return isHot ? Color.rencan.towerCrit : Color.rencan.towerInk
    }

    private var badge: some View {
        Text(TowerText.badge(slot.count))
            .font(RencanType.towerBadge)
            .foregroundStyle(Color.rencan.cardText)
            .contentTransition(.numericText())
            .animation(.snappy(duration: Metrics.badgeSeconds), value: slot.count)
            .padding(.horizontal, Metrics.badgeInset)
            .frame(minWidth: Metrics.badgeSize, minHeight: Metrics.badgeSize)
            .background(Color.rencan.cardBase, in: Capsule())
            .offset(Metrics.badgeOffset)
    }
}

/// 戰場下面的大按鈕：主要的金棕底，次要的深棕半透明底。
struct TowerPlateButtonStyle: ButtonStyle {
    private static let pressedScale: CGFloat = 0.96
    private static let pressSeconds: Double = 0.15
    private static let quietOpacity: Double = 0.55
    var isPrimary = true

    private var fill: Color {
        isPrimary
            ? Color.rencan.cardTitle : Color.rencan.towerPlate.opacity(Self.quietOpacity)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RencanType.headline)
            .foregroundStyle(Color.rencan.towerInk)
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.buttonHeight)
            .background(
                fill, in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .scaleEffect(configuration.isPressed ? Self.pressedScale : 1)
            .animation(.snappy(duration: Self.pressSeconds), value: configuration.isPressed)
    }
}
