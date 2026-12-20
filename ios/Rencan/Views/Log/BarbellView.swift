import RencanCore
import SwiftUI

/// 這支槓鈴自己的版面常數（位置照畫板 FeelRencanAfter 的第 1 塊）。
private enum Metrics {
    /// 整支槓鈴的高度，也是最重那片槓片的高度
    static let height: CGFloat = 64
    /// 最輕那片槓片的高度
    static let shortestPlate: CGFloat = 20
    static let plateWidth: CGFloat = 8
    static let plateGap: CGFloat = 2
    static let plateCornerRadius: CGFloat = 3
    /// 槓的粗細
    static let barThickness: CGFloat = 5
    /// 兩邊槓片中間握的那一段：片少時留寬一點，片多時縮到最窄
    static let gripMinimumWidth: CGFloat = 40
    static let gripMaximumWidth: CGFloat = 120
    /// 槓片外面露出的槓頭
    static let sleeveMinimumWidth: CGFloat = 6
    /// 破紀錄時槓中間往下彎多少
    static let bendDepth: CGFloat = 5
    /// 槓彎下去的彈一下
    static let bendResponse: Double = 0.35
    static let bendDamping: Double = 0.5
    /// 新的一片從外面滑進來的距離與秒數
    static let slideDistance: CGFloat = 24
    static let slideSeconds: Double = 0.22
}

/// 記一筆表單重量那張卡上的槓鈴（2026-12-20 手感層「疊槓片」「槓鈴微彎」）：
/// 重量每加 2.5 公斤，一邊多 1.25 公斤，新的槓片從外面滑上槓；這一組會破紀錄時槓中間微微一彎。
/// 掛哪些片由 RencanCore 的 Plates 拆，這裡只畫。純裝飾，重量的數字在下面，VoiceOver 不念它。
/// 開了減少動態效果就直接換，不滑、不彈。
struct BarbellView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 一邊的槓片，由內到外（Plates.perSide）。
    let plates: [Double]
    /// 這一組會破紀錄：槓彎下去。
    let isBent: Bool

    var body: some View {
        HStack(spacing: Metrics.plateGap) {
            Spacer(minLength: Metrics.sleeveMinimumWidth)
            side(Array(slots.reversed()), from: -Metrics.slideDistance)
            Color.clear
                .frame(minWidth: Metrics.gripMinimumWidth, maxWidth: Metrics.gripMaximumWidth)
            side(slots, from: Metrics.slideDistance)
            Spacer(minLength: Metrics.sleeveMinimumWidth)
        }
        .frame(height: Metrics.height)
        .background {
            BarShape(bend: isBent ? Metrics.bendDepth : 0)
                .stroke(
                    Color.rencan.textTertiary,
                    style: StrokeStyle(lineWidth: Metrics.barThickness, lineCap: .round)
                )
        }
        .animation(reduceMotion ? nil : .easeOut(duration: Metrics.slideSeconds), value: plates)
        .animation(reduceMotion ? nil : bendAnimation, value: isBent)
        .accessibilityHidden(true)
    }

    private var bendAnimation: Animation {
        .spring(response: Metrics.bendResponse, dampingFraction: Metrics.bendDamping)
    }

    /// 一邊的槓片，由內到外。位置加重量當身分：同一個位置換了一片（1.25 換成 2.5）也算新的一片，
    /// 會從外面滑進來。
    private var slots: [PlateSlot] {
        plates.enumerated().map { PlateSlot(id: "\($0.offset)-\($0.element)", plateKg: $0.element) }
    }

    private func side(_ items: [PlateSlot], from slideX: CGFloat) -> some View {
        ForEach(items) { item in
            RoundedRectangle(cornerRadius: Metrics.plateCornerRadius)
                .fill(color(of: item.plateKg))
                .frame(width: Metrics.plateWidth, height: height(of: item.plateKg))
                .transition(.offset(x: slideX).combined(with: .opacity))
        }
    }

    /// 這片在 Plates.sizesKg 排第幾（0 最重）；表上沒有的重量當最輕的。
    private func rank(of plateKg: Double) -> Int {
        Plates.sizesKg.firstIndex(of: plateKg) ?? Plates.sizesKg.count - 1
    }

    /// 越重的片越高，最重的跟槓鈴一樣高。
    private func height(of plateKg: Double) -> CGFloat {
        let steps = CGFloat(max(1, Plates.sizesKg.count - 1))
        let shrink = (Metrics.height - Metrics.shortestPlate) / steps
        return Metrics.height - shrink * CGFloat(rank(of: plateKg))
    }

    /// 槓片的顏色照健身房常見的紅、藍、黃、綠，色票用 app 已經有的（印章紅、體魄靛藍、亮金、翠綠）；
    /// 5 公斤以下的小片用金棕與灰。
    private func color(of plateKg: Double) -> Color {
        switch rank(of: plateKg) {
        case 0:
            return Color.rencan.seal
        case 1:
            return Color.rencan.achievement(.physique)
        case 2:
            return Color.rencan.bright
        case 3:
            return Color.rencan.sparkJade
        case 4:
            return Color.rencan.strong
        default:
            return Color.rencan.textSecondary
        }
    }
}

/// 槓上的一片。
private struct PlateSlot: Identifiable {
    let id: String
    let plateKg: Double
}

/// 槓本身：一條橫線，bend 大於 0 時中間往下彎。
private struct BarShape: Shape {
    var bend: CGFloat

    var animatableData: CGFloat {
        get { bend }
        set { bend = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY - bend))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY - bend),
            control: CGPoint(x: rect.midX, y: rect.midY + bend)
        )
        return path
    }
}
