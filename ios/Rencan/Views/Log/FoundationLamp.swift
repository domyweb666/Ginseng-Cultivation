import RencanCore
import SwiftUI

/// 根基燈自己的版面常數。
private enum Metrics {
    static let lampSize: CGFloat = 12
    /// 燈外面那圈光暈
    static let glowRadius: CGFloat = 5
    static let glowOpacity: Double = 0.5
    /// 換顏色用多久
    static let blendSeconds: Double = 0.6
}

/// 體組成表單上的根基燈（2026-12-20 手感層「平滑的根基燈」）：體脂率打到哪，燈跟著是
/// 穩固（綠）、浮動（金）、不穩（紅），換色是慢慢轉過去的，不會一下跳紅。
/// 哪一種由 RencanCore 的 Formulas.bodyFatGate 決定，男女門檻不同。旁邊有字，不只靠顏色分。
/// 開了減少動態效果就直接換色。
struct FoundationLamp: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let gate: BodyFatGate

    var body: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Circle()
                .fill(color)
                .frame(width: Metrics.lampSize, height: Metrics.lampSize)
                .shadow(color: color.opacity(Metrics.glowOpacity), radius: Metrics.glowRadius)
                .accessibilityHidden(true)
            Text(title)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .contentTransition(.opacity)
            Spacer(minLength: 0)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: Metrics.blendSeconds), value: kind)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("foundation-lamp")
    }

    /// 三種裡的哪一種。不穩帶的「超過多少」每打一個字都在變，換色只看種類。
    private var kind: Int {
        switch gate {
        case .stable:
            return 0
        case .wavering:
            return 1
        case .unstable:
            return 2
        }
    }

    private var color: Color {
        switch gate {
        case .stable:
            return Color.rencan.sparkJade
        case .wavering:
            return Color.rencan.bright
        case .unstable:
            return Color.rencan.destructive
        }
    }

    /// 說法跟境界碑上那一行一樣（SteleView.gateText）。
    private var title: String {
        switch gate {
        case .stable:
            return "根基穩固"
        case .wavering:
            return "根基浮動，離門檻不到 2 個百分點"
        case .unstable:
            return "根基不穩，這次不算進體魄"
        }
    }
}
