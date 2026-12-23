import RencanCore
import SwiftUI

// 幾個畫面都會用到的小元件（畫布 https://claude.ai/artifact/R99HXs3rb9xRRaKEZNUZg2）。

/// 小標籤：等級（大成）、根基（根基穩固・體脂 15.0%）。
struct RencanChip: View {
    let text: String
    var isWarning = false

    var body: some View {
        Text(text)
            .font(RencanType.caption)
            .foregroundStyle(isWarning ? Color.rencan.destructive : Color.rencan.strong)
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(
                isWarning ? Color.rencan.destructiveSoft : Color.rencan.soft, in: Capsule()
            )
    }
}

/// 區塊標題（今天的修煉、十九門功法）。
struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(RencanType.title3)
            .accessibilityAddTraits(.isHeader)
    }
}

/// 統計格裡的一格：大數字加單位，下面一行說明。
struct StatCell: View {
    let value: String
    let unit: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(RencanType.statNumber)
                Text(unit)
                    .font(RencanType.footnote.weight(.semibold))
            }
            Text(caption)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// 淡金底的統計格外框，裡面放三個 StatCell。
struct StatPanel<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .top, spacing: RencanLayout.itemSpacing) {
            content
        }
        .padding(RencanLayout.panelPadding)
        .background(
            Color.rencan.tint, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
        .overlay(
            RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
                .stroke(Color.rencan.soft)
        )
    }
}

/// 一條進度條：走了百分之幾。
struct ProgressBar: View {
    /// 0 到 100
    let percent: Double
    var isMuted = false
    /// 走過那段的顏色。境界頁第一屏改用 strong（2026-12-09 改版 A：實心產品色只留給記一筆），
    /// 其他地方照舊用產品色。
    var fillColor = Color.rencan.accent

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.rencan.soft)
                Capsule()
                    .fill(isMuted ? Color.rencan.textTertiary : fillColor)
                    .frame(width: proxy.size.width * CGFloat(max(0, min(100, percent)) / 100))
            }
        }
        .frame(height: RencanLayout.barHeight)
    }
}

/// 幾格亮幾格的分段條（功法卡的五階）。
struct SegmentBar: View {
    let total: Int
    let filled: Int
    /// 亮的那幾格的顏色。功法卡改用 strong（2026-12-09 改版 A：實心產品色只留給記一筆），
    /// 其他地方照舊用產品色。
    var fillColor = Color.rencan.accent

    var body: some View {
        HStack(spacing: RencanLayout.barGap) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? fillColor : Color.rencan.soft)
                    .frame(height: RencanLayout.barHeight)
            }
        }
    }
}

/// 表單上的圓形加減鈕。
struct RoundStepperButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(RencanType.headline)
                .foregroundStyle(Color.rencan.textPrimary)
                .frame(width: RencanLayout.stepperSize, height: RencanLayout.stepperSize)
                .background(Color.rencan.surfaceMuted, in: Circle())
        }
        // 自己畫了圓底：不設 plain 的話，手機開「按鈕形狀」時系統會在外面再墊一圈米色。
        .buttonStyle(.plain)
        // 按一下走一格，按住一直走：第一次記硬舉 100 公斤要從 20 走 32 格。
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}

/// 分段控制：長相照系統那顆，高度 44、字大一號（2026-11-23 多米選甲版：系統那顆只有 32 高，
/// 太扁不好按，而且改不了高度）。整格都按得到，選中的白底滑過去；開了減少動態效果就直接換。
/// 記一筆的腿推拉在用（分析頁 2026-12-23 改成結論卡後不用了）。
struct RencanSegmentedControl<Option>: View
where Option: Hashable & RawRepresentable, Option.RawValue == String {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace
    let title: String
    let options: [Option]
    @Binding var selection: Option

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                segment(option)
            }
        }
        .background(Color.rencan.separator, in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func segment(_ option: Option) -> some View {
        let isSelected = option == selection
        return Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds)) {
                selection = option
            }
        } label: {
            Text(option.rawValue)
                .font(RencanType.callout)
                .foregroundStyle(Color.rencan.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .frame(maxWidth: .infinity, minHeight: RencanLayout.segmentHeight)
                .background {
                    if isSelected {
                        thumb
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("segment-" + option.rawValue)
    }

    /// 選中那格的白底。
    private var thumb: some View {
        Capsule()
            .fill(Color.rencan.surface)
            .shadow(
                color: Color.rencan.shadow.opacity(RencanLayout.shadowOpacity),
                radius: RencanLayout.segmentShadowRadius,
                y: RencanLayout.segmentShadowY
            )
            .padding(RencanLayout.segmentInset)
            .matchedGeometryEffect(id: "thumb", in: namespace)
    }
}

/// 列與列之間的細線。
struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.rencan.separator)
            .frame(height: 1)
    }
}

/// 小提示與「復原」列。小提示 2.6 秒自己消失，復原 5 秒；倒數是這裡管的，所以同一時間畫面上只能有一份。
/// 境界、分析、設定掛在目前那一頁的底部；園子那一頁掛在上面（isOnTop），底下要留給「打關主」。
struct FlowBanners: View {
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    /// 園子那一頁的那一份：放在上面。識別碼照戰場頂端那一句叫 tower-toast，也一樣不擋手指，
    /// 壓在標題與圖鑑鈕上面的那幾秒照樣點得到。
    var isOnTop = false

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            if let undo = flow.undo {
                undoBar(undo)
            }
            if let toast = flow.toast {
                banner(Text(toast.text))
                    .allowsHitTesting(!isOnTop)
                    .accessibilityIdentifier(isOnTop ? "tower-toast" : "toast")
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .animation(.easeOut(duration: RencanLayout.fadeSeconds), value: flow.toast)
        .animation(.easeOut(duration: RencanLayout.fadeSeconds), value: flow.undo)
        .task(id: flow.toast) {
            guard flow.toast != nil, await Task.pause(seconds: AppFlow.toastSeconds) else { return }
            flow.toast = nil
        }
        .task(id: flow.undo) {
            guard flow.undo != nil, await Task.pause(seconds: AppFlow.undoSeconds) else { return }
            flow.undo = nil
        }
    }

    private func undoBar(_ snapshot: LiftSnapshot) -> some View {
        HStack {
            Text("已刪除一筆修煉")
            Spacer()
            Button("復原") {
                do {
                    try store.restore(snapshot)
                    flow.undo = nil
                } catch {
                    flow.showError(error)
                }
            }
            .font(RencanType.callout)
            .foregroundStyle(Color.rencan.bright)
        }
        .modifier(BannerStyle())
    }

    private func banner(_ text: Text) -> some View {
        text
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(BannerStyle())
    }
}

/// 小提示的深色底。
struct BannerStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.canvas)
            .padding(.horizontal, RencanLayout.cardPadding)
            .padding(.vertical, RencanLayout.groupSpacing)
            .background(
                Color.rencan.textPrimary,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
    }
}
