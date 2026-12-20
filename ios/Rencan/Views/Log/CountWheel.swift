import SwiftUI

/// 撥輪自己的版面常數。
private enum Metrics {
    /// 手指拖多遠算走一格
    static let pointsPerStep: CGFloat = 22
    /// 拖超過這麼遠才開始算，免得只是想捲表單就動到數字
    static let dragStart: CGFloat = 8
    /// 數字換一格的秒數
    static let rollSeconds: Double = 0.15
    /// 撥輪最窄多寬：手指要有地方拖
    static let minimumWidth: CGFloat = 44
}

/// 次數、組數中間那個數字（2026-12-20 手感層「撥輪次數」）：上下各露出前一格、後一格，
/// 手指在數字上往上拖數字變大、往下拖變小，每走一格「咔」一下。
/// 兩邊的加減鈕照舊（LiftFieldsView），想快就按住加減鈕，不必用拖的。
/// 開了減少動態效果數字直接換，不滾。
struct CountWheel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    /// 手指放下那一刻的數字；沒在拖是 nil。
    @State private var dragStartValue: Int?

    var body: some View {
        VStack(spacing: 0) {
            neighbor(value - step)
            Text(String(value))
                .font(RencanType.mediumNumber)
                .contentTransition(.numericText(value: Double(value)))
                .accessibilityLabel("\(title) \(value)")
            neighbor(value + step)
        }
        .frame(minWidth: Metrics.minimumWidth)
        .contentShape(Rectangle())
        .gesture(drag)
        .animation(reduceMotion ? nil : .easeOut(duration: Metrics.rollSeconds), value: value)
    }

    /// 上面、下面露出來的那一格。超出範圍就留白，撥輪的高度不變。
    private func neighbor(_ number: Int) -> some View {
        Text(range.contains(number) ? String(number) : " ")
            .font(RencanType.subheadline.monospacedDigit())
            .foregroundStyle(Color.rencan.textTertiary)
            .contentTransition(.numericText(value: Double(number)))
            .accessibilityHidden(true)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: Metrics.dragStart)
            .onChanged { gesture in
                let start = dragStartValue ?? value
                dragStartValue = start
                // 往上拖是負的：下面那一格（比較大的數字）滾上來。
                let steps = Int((-gesture.translation.height / Metrics.pointsPerStep).rounded())
                let target = max(range.lowerBound, min(range.upperBound, start + steps * step))
                guard target != value else { return }
                value = target
                HapticsService.tick()
            }
            .onEnded { _ in
                dragStartValue = nil
            }
    }
}
