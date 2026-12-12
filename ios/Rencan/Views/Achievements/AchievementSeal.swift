import RencanCore
import SwiftUI
import UIKit

/// 貼紙各部位對貼紙邊長的比例（照豆鍵的 StickerView）。
private enum Metrics {
    /// 拿到的貼紙底下的影子
    static let shadowOpacity: Double = 0.36
    static let shadowRadiusScale: CGFloat = 0.035
    static let shadowYScale: CGFloat = 0.04
    /// 沒拿到的剪影有多淡；秘密的更淡
    static let silhouetteOpacity: Double = 0.15
    static let secretSilhouetteOpacity: Double = 0.1
    /// 剪影中間的問號
    static let questionScale: CGFloat = 0.4
    static let questionOpacity: Double = 0.72
    /// 剪影中間的進度環：佔貼紙幾成、線多粗、百分比字多大
    static let ringScale: CGFloat = 0.42
    static let ringLineScale: CGFloat = 0.06
    static let ringTextScale: CGFloat = 0.14
    /// 問號、進度環比正中間低一點，對齊貼紙的身體
    static let markOffsetScale: CGFloat = 0.02
    /// 進度環從 12 點鐘方向起畫
    static let ringStartDegrees: Double = -90
    /// 沒有貼紙圖時退回的方形印章
    static let cornerScale: CGFloat = 0.18
    static let glyphScale: CGFloat = 0.62
    static let outlineScale: CGFloat = 0.04
}

/// 一張成就的貼紙（2026-12-13 改照豆鍵）：拿到的是原圖加影子；沒拿到的是同一張圖壓成淡淡的奶油色剪影，
/// 中間一圈金色進度環和百分比；秘密沒拿到的剪影更淡、中間一個問號，不畫進度（不透露）。
/// 只在深色底（成就頁、入口卡、詳情、橫幅）上用。Assets 裡沒有那張圖時退回刻字的方形印章。
/// 純裝飾，旁白唸外面那層的字。
struct AchievementSeal: View {
    let status: AchievementStatus
    let size: CGFloat

    var body: some View {
        Group {
            if let sticker = UIImage(named: status.achievement.imageName) {
                stickerFace(sticker)
            } else {
                stamp
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var isEarned: Bool { status.isEarned }
    private var isHiddenSecret: Bool { status.achievement.isSecret && !isEarned }

    @ViewBuilder private func stickerFace(_ sticker: UIImage) -> some View {
        if isEarned {
            Image(uiImage: sticker)
                .resizable()
                .scaledToFit()
                .shadow(
                    color: Color.rencan.shadow.opacity(Metrics.shadowOpacity),
                    radius: size * Metrics.shadowRadiusScale, y: size * Metrics.shadowYScale
                )
        } else {
            let silhouette =
                isHiddenSecret ? Metrics.secretSilhouetteOpacity : Metrics.silhouetteOpacity
            ZStack {
                Image(uiImage: sticker)
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .foregroundStyle(Color.rencan.achievementCream.opacity(silhouette))
                mark
            }
        }
    }

    @ViewBuilder private var mark: some View {
        if isHiddenSecret {
            Text(verbatim: "?")
                .font(.system(size: size * Metrics.questionScale, weight: .bold, design: .rounded))
                .foregroundStyle(Color.rencan.achievementCream.opacity(Metrics.questionOpacity))
                .offset(y: size * Metrics.markOffsetScale)
        } else {
            ring
        }
    }

    /// 剪影中間的一圈進度和百分比。
    private var ring: some View {
        let line = size * Metrics.ringLineScale
        return ZStack {
            Circle()
                .stroke(Color.rencan.achievementRingTrack, lineWidth: line)
            Circle()
                .trim(from: 0, to: CGFloat(status.progress))
                .stroke(Color.rencan.bright, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(Metrics.ringStartDegrees))
            Text(verbatim: "\(AchievementText.percent(status))%")
                .font(.system(size: size * Metrics.ringTextScale, weight: .bold).monospacedDigit())
                .foregroundStyle(Color.rencan.achievementCream)
        }
        .frame(width: size * Metrics.ringScale, height: size * Metrics.ringScale)
        .offset(y: size * Metrics.markOffsetScale)
    }

    /// 方形印章：拿到的實心，沒拿到的只有輪廓。只在找不到貼紙圖時用。
    private var stamp: some View {
        let shape = RoundedRectangle(cornerRadius: size * Metrics.cornerScale)
        let glyph = isHiddenSecret ? AchievementText.secretGlyph : status.achievement.glyph
        let color = Color.rencan.achievement(status.achievement.category)
        let outline = size * Metrics.outlineScale
        return Text(glyph)
            .font(RencanType.achievementGlyph(size * Metrics.glyphScale))
            .foregroundStyle(isEarned ? Color.rencan.onSeal : Color.rencan.achievementCreamTertiary)
            .frame(width: size, height: size)
            .background {
                if isEarned {
                    shape.fill(color)
                } else {
                    shape.strokeBorder(Color.rencan.achievementCreamTertiary, lineWidth: outline)
                }
            }
    }
}

/// 剛拿到、還沒點開看過的那張右上角的「新」：金底深字（照豆鍵）。
struct AchievementNewTag: View {
    var body: some View {
        Text(AchievementText.newTag)
            .font(RencanType.caption.weight(.bold))
            .foregroundStyle(Color.rencan.onBright)
            .padding(.horizontal, RencanLayout.itemSpacing)
            .padding(.vertical, RencanLayout.barGap / 2)
            .background(Color.rencan.bright, in: Capsule())
            .accessibilityHidden(true)
    }
}

/// 貼紙格子、入口卡小卡：按下去縮一點。
struct AchievementPressStyle: ButtonStyle {
    private static let pressedScale: CGFloat = 0.96
    private static let pressSeconds: Double = 0.12

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? Self.pressedScale : 1)
            .animation(.easeOut(duration: Self.pressSeconds), value: configuration.isPressed)
    }
}

/// 金框小膠囊：詳情上面的「12 月 9 日拿到」「走了 40%」。
struct AchievementPill: View {
    private static let borderWidth: CGFloat = 1.5
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(RencanType.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .overlay {
                Capsule().strokeBorder(color, lineWidth: Self.borderWidth)
            }
    }
}
