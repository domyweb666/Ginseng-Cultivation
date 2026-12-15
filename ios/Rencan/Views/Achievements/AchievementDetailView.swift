import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 大貼紙最大多大、舞台最矮多高、佔舞台幾成
    static let stickerMaxSize: CGFloat = 290
    static let stageMinHeight: CGFloat = 160
    static let stickerShare: CGFloat = 0.9
    /// 內容的左右、上下內距，名稱、條件之間
    static let horizontalPadding: CGFloat = 28
    static let topPadding: CGFloat = 36
    static let nameTopPadding: CGFloat = 20
    /// 背後那團光：中心位置、半徑、拿到與沒拿到時多亮
    static let glowCenter = UnitPoint(x: 0.5, y: 0.58)
    static let glowRadius: CGFloat = 260
    static let glowEarned: Double = 0.16
    static let glowLocked: Double = 0.05
    /// 貼紙平常斜著放幾度
    static let restRotation: Double = -4
    /// 新拿到的貼紙貼上來之前：放大、轉、往上
    static let unstuckScale: CGFloat = 1.4
    static let unstuckRotation: Double = -16
    static let unstuckOffset: CGFloat = -36
    /// 拖動：手指走一點轉幾度、3D 的透視
    static let dragDegreesPerPoint: Double = 0.3
    static let perspective: CGFloat = 0.6
    /// 沒拿到的反光淡一點
    static let lockedGlareOpacity: Double = 0.35
}

/// 動畫（照豆鍵的秒數）。
private enum Motion {
    /// 大貼紙放開手彈回原本的角度
    static let settle = Animation.spring(duration: 0.5, bounce: 0.3)
    /// 新拿到的貼紙「啪」貼上來；等表單升上來再開始
    static let stick = Animation.spring(duration: 0.62, bounce: 0.35).delay(0.25)
}

/// 一張成就的詳情（彈出表單，2026-12-13 照豆鍵的詳情）：深棕底，日期膠囊、名稱、條件、大貼紙、關閉。
/// 大貼紙可以用手指拖著轉（有上限角度，放開彈回），一條斜的反光跟著角度走、只落在貼紙上。
/// 新拿到的（還沒看過）打開時貼紙「啪」貼上來。減少動態效果開著：不轉、不貼。
/// 拿到的點開就算看過，「新」與分頁列的小紅點跟著消掉。
/// 從入口卡、橫幅打開時掛在三頁那層的表單；從成就頁打開時疊在成就頁上面，所以關閉用 dismiss，
/// 不動 flow.sheet（動了會連成就頁一起關掉）。
struct AchievementDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    let code: String
    let digest: Digest
    /// 已經貼好了。打開時才決定：看過的直接貼好，新拿到的從還沒貼（nil）動畫貼上來。
    @State private var stuck: Bool?
    @State private var tilt = StickerTilt.rest
    /// 這次拖動開始時的角度；沒在拖是 nil
    @State private var dragStart: StickerTilt?

    var body: some View {
        content
            .padding(.horizontal, Metrics.horizontalPadding)
            .padding(.top, Metrics.topPadding)
            .padding(.bottom, RencanLayout.sectionSpacing)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.rencan.achievementBackground.ignoresSafeArea())
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
    }

    private var statusResult: Result<AchievementStatus?, Error> {
        Result { try achievements.report(for: digest, revision: store.revision).status(code: code) }
    }

    @ViewBuilder private var content: some View {
        switch statusResult {
        case .success(let status):
            if let status {
                detail(status)
            } else {
                // 代號對不到（例如之後拿掉了一張）：照實說，不顯示空白頁。
                message("找不到這張成就")
            }
        case .failure(let error):
            message(RencanError.message(for: error))
        }
    }

    private func detail(_ status: AchievementStatus) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: RencanLayout.itemSpacing) {
                AchievementPill(
                    text: AchievementText.pill(status, today: digest.today),
                    color: status.isEarned
                        ? Color.rencan.bright : Color.rencan.achievementCreamSecondary
                )
                Text(AchievementText.shownName(status))
                    .font(RencanType.realmName)
                    .foregroundStyle(Color.rencan.achievementCream)
                    .padding(.top, Metrics.nameTopPadding)
                    .accessibilityAddTraits(.isHeader)
                Text(AchievementText.shownCondition(status))
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.achievementCreamSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("achievement-detail")
            stage(status)
            if !reduceMotion {
                Text(status.isEarned ? AchievementText.hintEarned : AchievementText.hintLocked)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.achievementCreamTertiary)
                    .padding(.bottom, RencanLayout.groupSpacing)
                    .accessibilityHidden(true)
            }
            closeButton
        }
        .background(glow(status))
        .onAppear {
            appear(status)
        }
    }

    /// 背後一團淡淡的光，拿到的亮一點。
    private func glow(_ status: AchievementStatus) -> some View {
        // 陣列寫成一行：多行的陣列 swift-format 要結尾逗號、SwiftLint 不准，兩邊打架。
        let light = Color.rencan.achievementCream.opacity(
            status.isEarned ? Metrics.glowEarned : Metrics.glowLocked
        )
        return RadialGradient(
            colors: [light, light.opacity(0)],
            center: Metrics.glowCenter, startRadius: 0, endRadius: Metrics.glowRadius
        )
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// 放大貼紙的地方。整塊都能拖（手指不用剛好按在貼紙上）。
    private func stage(_ status: AchievementStatus) -> some View {
        GeometryReader { geo in
            let side = min(
                min(geo.size.width, geo.size.height) * Metrics.stickerShare, Metrics.stickerMaxSize
            )
            sticker(status, side: side)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(minHeight: Metrics.stageMinHeight)
        .contentShape(Rectangle())
        .gesture(turn, including: reduceMotion ? .none : .all)
    }

    private func sticker(_ status: AchievementStatus, side: CGFloat) -> some View {
        let isStuck = stuck ?? false
        return AchievementSeal(status: status, size: side)
            .overlay {
                glare(status)
            }
            .rotationEffect(.degrees(Metrics.restRotation))
            .rotation3DEffect(
                .degrees(tilt.y), axis: (x: 0, y: 1, z: 0), perspective: Metrics.perspective
            )
            .rotation3DEffect(
                .degrees(tilt.x), axis: (x: 1, y: 0, z: 0), perspective: Metrics.perspective
            )
            .scaleEffect(isStuck ? 1 : Metrics.unstuckScale)
            .rotationEffect(.degrees(isStuck ? 0 : Metrics.unstuckRotation))
            .offset(y: isStuck ? 0 : Metrics.unstuckOffset)
            .opacity(isStuck ? 1 : 0)
    }

    /// 反光：一條斜的亮帶，左右轉時從一邊掃到另一邊；用貼紙圖本身當遮罩，只亮在貼紙形狀上。
    /// 亮帶的位置照豆鍵原型換算，轉到底就掃出貼紙外。
    private func glare(_ status: AchievementStatus) -> some View {
        let center = 1.4925 - 2 * (0.5 - tilt.y / StickerTilt.limit * 0.45)
        let white = Color.rencan.achievementCream
        let start = Gradient.Stop(color: white.opacity(0), location: 0.4)
        let peak = Gradient.Stop(color: white.opacity(0.5), location: 0.485)
        let tail = Gradient.Stop(color: white.opacity(0.12), location: 0.51)
        let end = Gradient.Stop(color: white.opacity(0), location: 0.58)
        return LinearGradient(
            stops: [start, peak, tail, end],
            startPoint: UnitPoint(x: center - 1.36, y: -0.13),
            endPoint: UnitPoint(x: center + 1.36, y: 1.13)
        )
        .mask {
            Image(status.achievement.imageName)
                .resizable()
                .scaledToFit()
        }
        .opacity(status.isEarned ? 1 : Metrics.lockedGlareOpacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 拖著轉：只有一個 DragGesture(minimumDistance: 0)，不疊點擊手勢（豆鍵踩過：疊了拖要走約 45 點才成立）。
    /// 上下拖轉 X 軸、左右拖轉 Y 軸，各自有上限；放開彈回原本的角度。
    private var turn: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let start = dragStart ?? tilt
                if dragStart == nil {
                    dragStart = tilt
                }
                tilt = StickerTilt(
                    x: StickerTilt.clamp(
                        start.x - value.translation.height * Metrics.dragDegreesPerPoint
                    ),
                    y: StickerTilt.clamp(
                        start.y + value.translation.width * Metrics.dragDegreesPerPoint
                    )
                )
            }
            .onEnded { _ in
                dragStart = nil
                withAnimation(Motion.settle) {
                    tilt = .rest
                }
            }
    }

    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Text(AchievementText.close)
                .font(RencanType.headline)
                .foregroundStyle(Color.rencan.onBright)
                .frame(maxWidth: .infinity, minHeight: RencanLayout.buttonHeight)
                .background(Color.rencan.bright, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(AchievementPressStyle())
    }

    /// 打開時：新拿到的貼上來，拿到的記成看過。
    private func appear(_ status: AchievementStatus) {
        guard stuck == nil else { return }
        let isNew = achievements.isNew(status)
        if status.isEarned {
            achievements.markSeen(code)
        }
        guard isNew, !reduceMotion else {
            stuck = true
            return
        }
        withAnimation(Motion.stick) {
            stuck = true
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.achievementCreamSecondary)
            .frame(maxWidth: .infinity)
    }
}

/// 大貼紙的角度（度）。沒人碰時微微斜著放（照豆鍵原型）。
private struct StickerTilt: Equatable {
    static let rest = StickerTilt(x: 6, y: -12)
    /// 最多轉幾度
    static let limit = 34.0

    var x: Double
    var y: Double

    static func clamp(_ degrees: Double) -> Double {
        min(limit, max(-limit, degrees))
    }
}
