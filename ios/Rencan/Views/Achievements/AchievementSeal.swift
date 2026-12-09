import RencanCore
import SwiftUI
import UIKit

/// 印章各部位對印章邊長的比例。
private enum Metrics {
    /// 沒拿到時印章縮在進度環裡面，佔幾成
    static let innerScale: CGFloat = 0.62
    static let cornerScale: CGFloat = 0.18
    static let glyphScale: CGFloat = 0.62
    /// 進度環、沒拿到的輪廓的粗細
    static let ringScale: CGFloat = 0.07
    static let outlineScale: CGFloat = 0.04
    /// 沒拿到時貼紙圖的淡法
    static let dimmedOpacity: Double = 0.35
    /// 進度環從 12 點鐘方向起畫
    static let ringStartDegrees: Double = -90
}

/// 一張成就的圖（2026-12-10）。這一版是印章，照境界碑的紅印章（SteleView 的 seal）另外寫：
/// 拿到的是類別色的實心印章、白字；沒拿到的是淡淡的輪廓加一圈進度環；
/// 秘密沒拿到的刻「？」、不畫進度環（不透露）。
/// 之後換成貼紙圖只改這裡：Assets 裡有 achievement-代號 那張圖就用圖，沒有才畫印章。
/// 純裝飾，旁白唸外面那層的字。
struct AchievementSeal: View {
    let status: AchievementStatus
    let size: CGFloat

    var body: some View {
        ZStack {
            if showsRing {
                ring
            }
            face
                .frame(width: faceSize, height: faceSize)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var isEarned: Bool { status.isEarned }
    private var isHiddenSecret: Bool { status.achievement.isSecret && !isEarned }
    private var showsRing: Bool { !isEarned && !isHiddenSecret }
    private var faceSize: CGFloat { showsRing ? size * Metrics.innerScale : size }
    private var color: Color { Color.rencan.achievement(status.achievement.category) }

    /// 秘密沒拿到時不拿貼紙圖，照舊畫刻「？」的印章，不然灰階的圖會把答案露出來。
    @ViewBuilder private var face: some View {
        if !isHiddenSecret, let sticker = UIImage(named: status.achievement.imageName) {
            Image(uiImage: sticker)
                .resizable()
                .scaledToFit()
                .saturation(isEarned ? 1 : 0)
                .opacity(isEarned ? 1 : Metrics.dimmedOpacity)
        } else {
            stamp
        }
    }

    /// 方形印章：拿到的實心，沒拿到的只有輪廓。
    private var stamp: some View {
        let shape = RoundedRectangle(cornerRadius: faceSize * Metrics.cornerScale)
        let glyph = isHiddenSecret ? AchievementText.secretGlyph : status.achievement.glyph
        return Text(glyph)
            .font(RencanType.achievementGlyph(faceSize * Metrics.glyphScale))
            .foregroundStyle(isEarned ? Color.rencan.onSeal : Color.rencan.textTertiary)
            .frame(width: faceSize, height: faceSize)
            .background {
                if isEarned {
                    shape.fill(color)
                } else {
                    shape.strokeBorder(
                        Color.rencan.textTertiary, lineWidth: faceSize * Metrics.outlineScale
                    )
                }
            }
    }

    /// 走了幾成：淡底一整圈，類別色從 12 點鐘方向順時針畫。
    private var ring: some View {
        let lineWidth = size * Metrics.ringScale
        return ZStack {
            Circle()
                .stroke(Color.rencan.soft, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(status.progress))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(Metrics.ringStartDegrees))
        }
        .padding(lineWidth / 2)
    }
}

/// 剛拿到、還沒點開看過的那張右上角的「新」。
struct AchievementNewTag: View {
    var body: some View {
        Text(AchievementText.newTag)
            .font(RencanType.caption)
            .foregroundStyle(Color.rencan.onSeal)
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(Color.rencan.destructive, in: Capsule())
            .accessibilityHidden(true)
    }
}
