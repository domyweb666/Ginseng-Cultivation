import SwiftUI

/// 成就貼紙的動態（2026-12-12 多米說成就要動感）。只動拿到的那幾張：沒拿到的是灰的，動了像在催人。
/// 開了減少動態效果就都不動；跑自動測試時也不跑會一直循環的那幾種，不然 XCUITest 等 app 閒下來會等很久。
private enum Motion {
    /// 閒著時上下浮、左右晃多少
    static let floatRise: CGFloat = 4
    static let swayDegrees: Double = 3
    /// 浮一趟幾秒：每張照代號錯開一點，一整排才不會同步上下
    static let floatBaseSeconds: Double = 1.6
    static let floatSpreadSeconds: Double = 0.5
    static let floatVariants = 5
    /// 打開詳情時彈出來：從多小、轉多少開始
    static let popStartScale: CGFloat = 0.3
    static let popStartDegrees: Double = -14
    static let popResponse: Double = 0.55
    static let popDamping: Double = 0.55
    /// 點一下跳起來：跳多高、壓扁多少
    static let jumpHeight: CGFloat = 26
    static let squashScale: CGFloat = 0.9
    static let stretchScale: CGFloat = 1.08
    /// 閃一道光：光帶寬佔貼紙幾成、斜幾度、多亮、掃過去幾秒、彈出後多久開始掃
    static let shineWidthRatio: CGFloat = 0.35
    static let shineDegrees: Double = 20
    static let shineOpacity: Double = 0.75
    static let shineSeconds: Double = 0.9
    static let shineDelaySeconds: Double = 0.35
    /// 橫幅上的小貼紙：彈進來後晃兩下
    static let bannerStartScale: CGFloat = 0.2
    static let wiggleDegrees: Double = 12
}

/// 會不會一直循環的動畫：減少動態效果、跑自動測試時都不跑。
@MainActor
private func allowsLoopingMotion(reduceMotion: Bool) -> Bool {
    !reduceMotion && !UITestSupport.isUITest
}

/// 拿到的貼紙閒著時輕輕浮、輕輕晃。seed 用成就代號，讓每張的節奏不一樣。
struct StickerIdleFloat: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isActive: Bool
    let seed: String

    @ViewBuilder func body(content: Content) -> some View {
        if isActive && allowsLoopingMotion(reduceMotion: reduceMotion) {
            content
                .phaseAnimator([false, true]) { view, isUp in
                    view
                        .offset(y: isUp ? -Motion.floatRise : 0)
                        .rotationEffect(.degrees(isUp ? Motion.swayDegrees : -Motion.swayDegrees))
                } animation: { _ in
                    .easeInOut(duration: seconds)
                }
        } else {
            content
        }
    }

    /// 照代號的字算一個 0 到 4 的格，換成 1.6 到 2.1 秒。不用 hashValue：每次開 app 都會變。
    private var seconds: Double {
        let slot = seed.unicodeScalars.reduce(0) { $0 + Int($1.value) } % Motion.floatVariants
        let step = Motion.floatSpreadSeconds / Double(Motion.floatVariants - 1)
        return Motion.floatBaseSeconds + Double(slot) * step
    }
}

/// 詳情頁的大貼紙：打開時彈出來、閃一道光，之後輕輕浮；點一下跳起來，手機輕輕震一下。
/// 沒拿到的照原樣放著，點了也沒反應。
struct StickerShowcase: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isEarned: Bool
    let seed: String
    @State private var hasPopped = false
    @State private var shineOffset: CGFloat = -1
    @State private var jumps = 0

    @ViewBuilder func body(content: Content) -> some View {
        if isEarned && !reduceMotion {
            lively(content)
        } else {
            content
        }
    }

    private func lively(_ content: Content) -> some View {
        content
            .overlay { shine.mask { content } }
            .keyframeAnimator(initialValue: JumpPose(), trigger: jumps) { view, pose in
                view
                    .scaleEffect(x: pose.scaleX, y: pose.scaleY, anchor: .bottom)
                    .offset(y: pose.lift)
            } keyframes: { _ in
                KeyframeTrack(\.scaleY) {
                    SpringKeyframe(Motion.squashScale, duration: 0.1)
                    SpringKeyframe(Motion.stretchScale, duration: 0.15)
                    SpringKeyframe(1, duration: 0.3)
                }
                KeyframeTrack(\.scaleX) {
                    SpringKeyframe(1 / Motion.squashScale, duration: 0.1)
                    SpringKeyframe(1 / Motion.stretchScale, duration: 0.15)
                    SpringKeyframe(1, duration: 0.3)
                }
                KeyframeTrack(\.lift) {
                    LinearKeyframe(0, duration: 0.1)
                    CubicKeyframe(-Motion.jumpHeight, duration: 0.2)
                    CubicKeyframe(0, duration: 0.25)
                }
            }
            .modifier(StickerIdleFloat(isActive: hasPopped, seed: seed))
            .scaleEffect(hasPopped ? 1 : Motion.popStartScale)
            .rotationEffect(.degrees(hasPopped ? 0 : Motion.popStartDegrees))
            .opacity(hasPopped ? 1 : 0)
            .contentShape(Rectangle())
            .onTapGesture { jumps += 1 }
            .sensoryFeedback(.impact(weight: .light), trigger: jumps)
            .onAppear(perform: pop)
    }

    /// 斜斜一道白光，從左邊掃到右邊；用貼紙本身當遮罩，只亮在貼紙上。
    private var shine: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            LinearGradient(
                colors: [
                    Color.rencan.onSeal.opacity(0),
                    Color.rencan.onSeal.opacity(Motion.shineOpacity),
                    Color.rencan.onSeal.opacity(0),
                ],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(width: width * Motion.shineWidthRatio)
            .rotationEffect(.degrees(Motion.shineDegrees))
            .offset(x: shineOffset * width)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
    }

    private func pop() {
        guard !hasPopped else { return }
        withAnimation(.spring(response: Motion.popResponse, dampingFraction: Motion.popDamping)) {
            hasPopped = true
        }
        withAnimation(
            .easeInOut(duration: Motion.shineSeconds).delay(Motion.shineDelaySeconds)
        ) {
            shineOffset = 1
        }
    }
}

/// 點一下跳起來那一下的姿勢：上下壓扁拉長、往上跳多高。
struct JumpPose {
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1
    var lift: CGFloat = 0
}

/// 拿到成就時橫幅上的小貼紙：彈進來再左右晃兩下。減少動態效果時不動。
struct StickerBannerPop: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasPopped = false
    @State private var wiggles = 0

    @ViewBuilder func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content
                .keyframeAnimator(initialValue: 0.0, trigger: wiggles) { view, degrees in
                    view.rotationEffect(.degrees(degrees))
                } keyframes: { _ in
                    KeyframeTrack {
                        CubicKeyframe(Motion.wiggleDegrees, duration: 0.12)
                        CubicKeyframe(-Motion.wiggleDegrees, duration: 0.18)
                        CubicKeyframe(Motion.wiggleDegrees / 2, duration: 0.15)
                        CubicKeyframe(0, duration: 0.15)
                    }
                }
                .scaleEffect(hasPopped ? 1 : Motion.bannerStartScale)
                .onAppear {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
                        hasPopped = true
                    }
                    wiggles += 1
                }
        }
    }
}

extension View {
    /// 拿到的成就貼紙閒著時輕輕浮。
    func stickerIdleFloat(isActive: Bool, seed: String) -> some View {
        modifier(StickerIdleFloat(isActive: isActive, seed: seed))
    }

    /// 詳情頁的大貼紙：彈出、閃光、浮、點了跳。
    func stickerShowcase(isEarned: Bool, seed: String) -> some View {
        modifier(StickerShowcase(isEarned: isEarned, seed: seed))
    }

    /// 橫幅上的小貼紙：彈進來晃兩下。
    func stickerBannerPop() -> some View {
        modifier(StickerBannerPop())
    }
}
