import RencanCore
import SwiftUI
import UIKit

/// 圖的版面常數，都是照外框大小的比例。
private enum Metrics {
    /// Assets 裡的圖名：tower-m11、tower-b1、tower-d01
    static let assetPrefix = "tower-"
    static let bossPrefix = "b"
    static let decorPrefix = "d"
    /// 身體佔外框多高、圓角多大
    static let bodyHeightRatio: CGFloat = 0.82
    static let bodyCornerRatio: CGFloat = 0.4
    /// 眼白、瞳孔、兩眼的間距、眼睛比正中間高多少
    static let eyeRatio: CGFloat = 0.16
    static let pupilRatio: CGFloat = 0.08
    static let eyeGapRatio: CGFloat = 0.16
    static let eyeLiftRatio: CGFloat = 0.06
    /// 關主頭上那條深色的帶子
    static let bandHeightRatio: CGFloat = 0.14
    static let bandTopRatio: CGFloat = 0.08
    /// 擺設：方塊的邊長、圓角、上面那個字
    static let decorSideRatio: CGFloat = 0.82
    static let decorCornerRatio: CGFloat = 0.22
    static let glyphRatio: CGFloat = 0.4
    /// 外面那圈淺色的邊，深色卡上才看得出輪廓
    static let outlineWidth: CGFloat = 2
    static let outlineOpacity: Double = 0.55
}

/// 妖怪、關主、擺設的圖（2026-12-20）。Assets 裡有 tower-代號 的圖（Assets.xcassets/Tower/）就用圖；
/// 沒有就用程式畫的造型頂著：妖怪是圓潤的色塊加兩個眼睛，關主頭上多一條帶子（大一號由呼叫的地方給），
/// 擺設是沒有臉的圓角色塊加名字的第一個字。之後把圖放進 Assets 就自動換，不用改程式。
/// 顏色只用設計代號；同一個代號永遠是同一個顏色。名字都寫在旁邊的字上，這張圖旁白不唸。
struct TowerArt: View {
    /// 圖鑑代號：m11（小怪）、b1（關主）、d01（擺設）
    let code: String
    let name: String
    /// 外框的邊長
    let size: CGFloat

    var body: some View {
        Group {
            if UIImage(named: assetName) != nil {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
            } else if code.hasPrefix(Metrics.decorPrefix) {
                decor
            } else {
                creature
            }
        }
        .frame(width: size, height: size, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private var assetName: String {
        Metrics.assetPrefix + code
    }

    /// 這個代號用哪個顏色：代號每個字的編號加起來，照順序輪。
    private var tone: Color {
        let palette = Color.rencan
        let warm = [palette.accent, palette.seal, palette.strong]
        let cool = [palette.sparkJade, palette.achievement(.gong), palette.achievement(.physique)]
        let tones = warm + cool + [palette.achievement(.secret)]
        let sum = code.unicodeScalars.reduce(0) { total, scalar in total + Int(scalar.value) }
        return tones[sum % tones.count]
    }

    private var outline: Color {
        Color.rencan.cardBase.opacity(Metrics.outlineOpacity)
    }

    @ViewBuilder
    private var creature: some View {
        let shape = RoundedRectangle(cornerRadius: size * Metrics.bodyCornerRatio)
        shape
            .fill(tone)
            .overlay(alignment: .top) {
                if code.hasPrefix(Metrics.bossPrefix) {
                    Rectangle()
                        .fill(Color.rencan.cardBand)
                        .frame(height: size * Metrics.bandHeightRatio)
                        .padding(.top, size * Metrics.bandTopRatio)
                }
            }
            .overlay {
                HStack(spacing: size * Metrics.eyeGapRatio) {
                    eye
                    eye
                }
                .offset(y: -size * Metrics.eyeLiftRatio)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(outline, lineWidth: Metrics.outlineWidth))
            .frame(width: size, height: size * Metrics.bodyHeightRatio)
    }

    private var eye: some View {
        Circle()
            .fill(Color.rencan.cardBase)
            .frame(width: size * Metrics.eyeRatio, height: size * Metrics.eyeRatio)
            .overlay {
                Circle()
                    .fill(Color.rencan.cardText)
                    .frame(width: size * Metrics.pupilRatio, height: size * Metrics.pupilRatio)
            }
    }

    @ViewBuilder
    private var decor: some View {
        let side = size * Metrics.decorSideRatio
        let shape = RoundedRectangle(cornerRadius: size * Metrics.decorCornerRatio)
        shape
            .fill(tone)
            .overlay {
                Text(String(name.prefix(1)))
                    .font(RencanType.achievementGlyph(size * Metrics.glyphRatio))
                    .foregroundStyle(Color.rencan.cardBase)
            }
            .overlay(shape.strokeBorder(outline, lineWidth: Metrics.outlineWidth))
            .frame(width: side, height: side)
    }
}
