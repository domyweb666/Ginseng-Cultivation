import Foundation
import Observation
import RencanCore
import SwiftUI

/// 往上拔的手感數字，照網頁稿（多米玩過說可以的那一版）。距離的單位是稿子上的點，寬 390。
enum GardenFeel {
    /// 往上拉多遠算一下、幾下拔出來
    static let tugDistance: Double = 105
    static let tugCount = 3
    /// 拔過 0、1、2 下之後，身體露出來多高
    static let rises: [Double] = [0, 26, 62]
    /// 拉的時候越拉越緊：最多伸長這麼多、多快到頂；身體跟著走幾成；往下壓只走一成
    static let stretchLimit: Double = 120
    static let stretchEase: Double = 110
    static let stretchLift: Double = 0.32
    static let pushShare: Double = 0.1
    /// 葉子、土堆被拉長多少（除數越大越硬）
    static let leafNarrow: Double = 900
    static let leafTall: Double = 190
    static let moundWide: Double = 1500
    static let moundTall: Double = 500
    /// 手指沒移到這麼遠就放開，當成點一下
    static let tapReach: Double = 12
    /// 放手彈回去。網頁稿每一格是「速度 = (速度 - 距離 × 0.22) × 0.72」，一秒 60 格，換算成這兩個數
    static let returnStiffness: Double = 680
    static let returnDamping: Double = 19.7
    /// 不拖、只按的人（旁白、自動測試）看到的那一下，和減少動態時收回去
    static let stepSeconds: Double = 0.15
    /// 拔出來之後幾秒出名字
    static let nameSeconds: Double = 0.68
    /// 晃多大：前兩下、拔出來
    static let tugShakeBase: Double = 3
    static let tugShakeStep: Double = 2
    static let popShake: Double = 14
}

/// 一塊土正在被拔：手指拉多遠、第幾下、拔出來了沒。
/// 存檔不在這裡：第三下由 GardenMorning 叫 TowerCenter.pick，存好了才開始播跳出來。
@MainActor
@Observable
final class GardenPull {
    enum Step: Equatable {
        case buried
        case flying(GardenHarvest)
        case named(GardenHarvest)
    }

    private(set) var step = Step.buried
    private(set) var stage = 0
    /// 葉子現在被拉長多少
    private(set) var stretch: Double = 0
    /// 抓過了，箭頭就收起來
    private(set) var hasGrabbed = false
    /// 只點不拉，提示換成怎麼拉
    private(set) var needsHint = false
    private(set) var grabbedAt: Date?
    /// 什麼時候跳出來的；減少動態時直接站在外面，是 nil
    private(set) var poppedAt: Date?
    let jolt = GardenJolt()
    /// 手指這一下從哪個高度開始、拉了多遠。沒按著是 nil
    private var origin: Double?
    private var reach: Double = 0

    var harvest: GardenHarvest? {
        switch step {
        case .buried:
            return nil
        case .flying(let harvest), .named(let harvest):
            return harvest
        }
    }

    /// 身體露出來多高。
    var lift: Double {
        GardenFeel.rises[min(stage, GardenFeel.rises.count - 1)] + stretch * GardenFeel.stretchLift
    }

    /// 手指在這個高度（稿子上的點）。回報是不是第三下，要拔出來了。
    func drag(to height: Double) -> Bool {
        guard step == .buried, stage < GardenFeel.tugCount else { return false }
        guard let start = origin else {
            origin = height
            reach = 0
            hasGrabbed = true
            grabbedAt = Date()
            return false
        }
        reach = start - height
        let eased = 1 - exp(-reach / GardenFeel.stretchEase)
        stretch = reach > 0 ? GardenFeel.stretchLimit * eased : reach * GardenFeel.pushShare
        guard reach > GardenFeel.tugDistance else { return false }
        // 手不用放開，從這裡接著拉下一下
        origin = height
        return tug()
    }

    /// 算一下。回報是不是第三下。
    func tug() -> Bool {
        guard step == .buried, stage < GardenFeel.tugCount else { return false }
        stage += 1
        stretch = 0
        reach = 0
        hasGrabbed = true
        needsHint = false
        guard stage < GardenFeel.tugCount else { return true }
        jolt.shake(GardenFeel.tugShakeBase + GardenFeel.tugShakeStep * Double(stage))
        jolt.throwDirt(.tug(stage))
        if stage == 1 {
            HapticsService.light()
        } else {
            HapticsService.plate()
        }
        return false
    }

    /// 手放開，或手勢被系統打斷。回報這一下是不是沒往上拉（只點了一下，或往下壓）。
    func release() -> Bool {
        guard origin != nil else { return false }
        origin = nil
        guard step == .buried, stage < GardenFeel.tugCount else { return false }
        withAnimation(returning) { stretch = 0 }
        return reach < GardenFeel.tapReach
    }

    func showHint() {
        needsHint = true
    }

    /// 存好了，跳出來。跟打倒關主同一種震動，是這一頁最重的一下。
    func pop(_ harvest: GardenHarvest) {
        origin = nil
        poppedAt = jolt.isStill ? nil : Date()
        step = jolt.isStill ? .named(harvest) : .flying(harvest)
        jolt.shake(GardenFeel.popShake)
        jolt.squash()
        jolt.throwDirt(.pop)
        HapticsService.success()
    }

    func showName() {
        guard case .flying(let harvest) = step else { return }
        step = .named(harvest)
        // 滿整百年：名字跳出來那一刻再重震一下、多噴一次土
        if harvest.growth?.century != nil {
            jolt.throwDirt(.pop)
            HapticsService.heavy()
        }
    }

    private var returning: Animation {
        guard !jolt.isStill else { return .easeOut(duration: GardenFeel.stepSeconds) }
        return .interpolatingSpring(
            stiffness: GardenFeel.returnStiffness, damping: GardenFeel.returnDamping
        )
    }
}

/// 土的反應：晃一下、土堆壓扁、噴土。減少動態、低耗電、自動測試時全部不動。
@MainActor
@Observable
final class GardenJolt {
    private(set) var shakenAt: Date?
    private(set) var shakeStrength: Double = 0
    private(set) var squashedAt: Date?
    private(set) var bursts: [GardenBurst] = []
    var isStill = false

    func shake(_ strength: Double) {
        guard !isStill else { return }
        shakeStrength = strength
        shakenAt = Date()
    }

    func squash() {
        guard !isStill else { return }
        squashedAt = Date()
    }

    func throwDirt(_ force: GardenBurst.Force) {
        guard !isStill else { return }
        let burst = GardenBurst(force: force)
        bursts.append(burst)
        Task {
            guard await Task.pause(seconds: GardenBurst.seconds) else { return }
            bursts.removeAll { $0.id == burst.id }
        }
    }
}

/// 噴一次土：每一塊從哪裡飛到哪裡，噴的那一刻就抽好。
struct GardenBurst: Identifiable {
    /// 幾塊、噴多遠
    struct Force {
        let count: Int
        let spread: Double

        static let pop = Force(count: 28, spread: 1.25)
        static let dive = Force(count: 16, spread: 1)
        /// 還沒拔出來的那兩下，第二下多幾塊
        static func tug(_ stage: Int) -> Force {
            Force(count: tugBase + tugStep * stage, spread: tugSpread)
        }

        private static let tugBase = 6
        private static let tugStep = 4
        private static let tugSpread: Double = 0.6
    }

    /// 最慢的一塊也落完了
    static let seconds: Double = 1
    let id = UUID()
    let startedAt = Date()
    let clods: [GardenClod]

    init(force: Force) {
        clods = (0..<force.count).map { _ in GardenClod(spread: force.spread) }
    }
}

/// 一塊土。
struct GardenClod {
    private static let startHalf: Double = 65
    private static let sizes: ClosedRange<Double> = 0...14
    private static let smallest: Double = 8
    private static let driftHalf: Double = 130
    private static let rises: ClosedRange<Double> = 0...170
    private static let lowestRise: Double = 60
    private static let falls: ClosedRange<Double> = 40...100
    private static let lives: ClosedRange<Double> = 0.6...0.95
    private static let topShare: Double = 0.4
    private static let topDrift: Double = 0.55
    private static let fadeShare: Double = 0.92
    private static let turnDegrees: Double = 500

    /// 從土堆正中間往旁邊多遠開始飛、多大塊
    let start: Double
    let size: Double
    private let drift: Double
    private let rise: Double
    private let fall: Double
    private let seconds: Double

    init(spread: Double) {
        start = Double.random(in: -Self.startHalf...Self.startHalf)
        fall = Double.random(in: Self.falls)
        seconds = Double.random(in: Self.lives)
        size = Self.smallest + Double.random(in: Self.sizes) * spread
        drift = Double.random(in: -Self.driftHalf...Self.driftHalf) * spread
        rise = Self.lowestRise + Double.random(in: Self.rises) * spread
    }

    /// 噴出來 elapsed 秒之後在哪；落完了是 nil。
    func pose(at elapsed: Double) -> TowerPose? {
        guard elapsed >= 0, elapsed < seconds else { return nil }
        let share = UnitCurve.easeOut.value(at: elapsed / seconds)
        let turn = Self.turnDegrees * share
        guard share > Self.topShare else {
            let part = share / Self.topShare
            return TowerPose(
                offsetX: drift * Self.topDrift * part, offsetY: -rise * part, degrees: turn
            )
        }
        let part = min(1, (share - Self.topShare) / (Self.fadeShare - Self.topShare))
        let drop = UnitCurve.easeIn.value(at: part)
        let across = Self.topDrift + (1 - Self.topDrift) * drop
        let fade = max(0, (share - Self.fadeShare) / (1 - Self.fadeShare))
        return TowerPose(
            offsetX: drift * across, offsetY: -rise + (rise + fall) * drop, degrees: turn,
            opacity: 1 - fade
        )
    }
}

/// 播一次就停的動作：走到幾成時是什麼樣子。數字照網頁稿。
struct GardenMove {
    struct Mark {
        let share: Double
        let pose: TowerPose
        /// 從這裡走到下一個樣子的快慢
        var curve = UnitCurve.linear
    }

    let seconds: Double
    var curve = UnitCurve.linear
    let marks: [Mark]

    /// 走了幾成時的樣子。
    func pose(at share: Double) -> TowerPose {
        let now = curve.value(at: max(0, min(1, share)))
        guard let next = marks.firstIndex(where: { $0.share > now }) else {
            return marks.last?.pose ?? TowerPose()
        }
        guard next > 0 else { return marks[next].pose }
        let from = marks[next - 1]
        let part = (now - from.share) / (marks[next].share - from.share)
        return from.pose.moving(to: marks[next].pose, share: from.curve.value(at: part))
    }

    static let rest = Mark(share: 1, pose: TowerPose())
    private static let begin = Mark(share: 0, pose: TowerPose())
}

extension GardenMove {
    /// 從土裡跳出來，落地壓一下
    static let pop = GardenMove(
        seconds: 0.9, curve: .easeOut,
        marks: [popStart, popTop, popLand, popSquash, popBounce, rest]
    )
    private static let popStart = Mark(
        share: 0, pose: TowerPose(scaleX: 0.7, scaleY: 1.2, offsetY: 150)
    )
    private static let popTop = Mark(
        share: 0.3, pose: TowerPose(scaleX: 0.9, scaleY: 1.12, offsetY: -190, degrees: -10),
        curve: .easeIn
    )
    private static let popLand = Mark(share: 0.62, pose: TowerPose(offsetY: -10))
    private static let popSquash = Mark(share: 0.7, pose: TowerPose(scaleX: 1.2, scaleY: 0.76))
    private static let popBounce = Mark(
        share: 0.84, pose: TowerPose(scaleX: 0.95, scaleY: 1.06, offsetY: -26)
    )

    /// 抓住葉子時抖一下
    static let wiggle = GardenMove(seconds: 0.16, marks: [wiggleLeft, wiggleRight, rest])
    private static let wiggleLeft = Mark(share: 0, pose: TowerPose(degrees: -4))
    private static let wiggleRight = Mark(share: 0.5, pose: TowerPose(degrees: 4))

    /// 土堆被壓一下
    static let squash = GardenMove(seconds: 0.32, marks: [begin, squashLow, squashHigh, rest])
    private static let squashLow = Mark(share: 0.3, pose: TowerPose(scaleX: 1.08, scaleY: 0.8))
    private static let squashHigh = Mark(share: 0.65, pose: TowerPose(scaleX: 0.97, scaleY: 1.08))

    /// 園子裡點一下，跳一下
    static let hop = GardenMove(seconds: 0.46, marks: [begin, hopLow, hopTop, hopLand, rest])
    private static let hopLow = Mark(share: 0.2, pose: TowerPose(scaleX: 1.1, scaleY: 0.84))
    private static let hopTop = Mark(
        share: 0.5, pose: TowerPose(scaleX: 0.95, scaleY: 1.07, offsetY: -44, degrees: 5)
    )
    private static let hopLand = Mark(share: 0.85, pose: TowerPose(scaleX: 1.08, scaleY: 0.88))

    /// 剛拔到的那隻掉進園子
    static let drop = GardenMove(
        seconds: 0.56, curve: .easeIn, marks: [dropStart, dropLand, dropSquash, rest]
    )
    private static let dropStart = Mark(share: 0, pose: TowerPose(offsetY: -300))
    private static let dropLand = Mark(share: 0.7, pose: TowerPose(), curve: .easeOut)
    private static let dropSquash = Mark(share: 0.82, pose: TowerPose(scaleX: 1.15, scaleY: 0.8))

    /// 整個畫面晃一下。這裡寫幾成，乘上晃多大（GardenJolt.shakeStrength）
    static let shake = GardenMove(seconds: 0.26, marks: shakeMarks)
    private static let shakeShares: [Double] = [0, 1, -1, 0.7, -0.6, 0.3, 0]
    private static let shakeRise: Double = -0.6
    private static let shakeMarks = shakeShares.enumerated().map { index, share in
        Mark(
            share: Double(index) / Double(shakeShares.count - 1),
            pose: TowerPose(offsetX: share, offsetY: abs(share) * shakeRise)
        )
    }
}

/// 播一次動作。startedAt 是 nil 就是平常的樣子；播完自己停，不再每一格重畫。
/// 樣子只跟「過了多久」有關，中途離開再回來也不會停在一半。
struct GardenMoving: ViewModifier {
    let move: GardenMove
    let startedAt: Date?
    /// 位移要乘多少：稿子上的點換成螢幕上的點
    let scale: CGFloat
    var anchor = UnitPoint.center
    @State private var finishedAt: Date?

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !isMoving)) { timeline in
            let shown = pose(at: timeline.date)
            content
                .scaleEffect(x: shown.scaleX, y: shown.scaleY, anchor: anchor)
                .rotationEffect(.degrees(shown.degrees), anchor: anchor)
                .offset(x: shown.offsetX * scale, y: shown.offsetY * scale)
                .opacity(shown.opacity)
        }
        .task(id: startedAt) {
            guard let startedAt else { return }
            let wait = max(0, startedAt.timeIntervalSinceNow) + move.seconds
            guard await Task.pause(seconds: wait) else { return }
            finishedAt = startedAt
        }
    }

    private var isMoving: Bool { startedAt != nil && startedAt != finishedAt }

    private func pose(at date: Date) -> TowerPose {
        guard let startedAt else { return TowerPose() }
        guard isMoving else { return move.pose(at: 1) }
        return move.pose(at: date.timeIntervalSince(startedAt) / move.seconds)
    }
}
