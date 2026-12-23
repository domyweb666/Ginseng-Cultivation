import RencanCore
import SwiftUI
import UIKit

/// 土堆那一頁的版面常數。位置與大小都是稿子（390×844）上的點。
private enum Metrics {
    /// 小怪從頭頂開始露出來
    static let monsterTop: CGFloat = 6
    /// 手抓得到的範圍
    static let zoneTop: CGFloat = 190
    static let zoneHeight: CGFloat = 500
    /// 跳出來之後站的地方
    static let outWidth: CGFloat = 240
    static let outMiddle: CGFloat = 470
    /// 星芒
    static let rayMiddle: CGFloat = 440
    static let rayInner: CGFloat = 76
    static let rayOuter: CGFloat = 369
    static let rayCount = 18
    static let rayOpacity: Double = 0.33
    static let rayTurnSeconds: Double = 40
    static let rayScale: Double = 0.2
    static let raySeconds: Double = 0.4
    /// 名字。nameRoom 是名字那一塊最多佔多高（大字加兩行小字，字級開到最大那一檔）
    static let nameTop: CGFloat = 150
    static let nameRoom: CGFloat = 148
    static let nameScale: Double = 0.3
    static let nameSeconds: Double = 0.36
    /// 箭頭
    static let arrowTop: CGFloat = 262
    static let arrowSize = CGSize(width: 44, height: 60)
    static let arrowEdge: CGFloat = 14
    static let arrowLine: CGFloat = 7
    static let arrowRise: Double = 20
    static let arrowSeconds: Double = 1.1
    static let frameSeconds: Double = 1.0 / 30
}

// MARK: 早上

/// 早上：抓住葉子往上拉，三下拔出來。第三下先存檔再播跳出來，播到一半關掉也不會不見。
/// 旁白把整塊土唸成一顆按鈕，按一下算一下。
struct GardenMorning: View {
    @Environment(TowerCenter.self) private var towers
    let setting: GardenSetting
    let bed: GardenBed
    /// 含這一塊，還有幾塊能拔
    let remaining: Int
    @Binding var isHolding: Bool
    let onKeep: () -> Void
    /// 這一塊已經不能拔了
    let onGone: () -> Void
    @State private var pull = GardenPull()
    /// 手指按著。手勢被系統打斷時不會叫 onEnded，靠它收尾
    @GestureState private var isHeld = false

    var body: some View {
        ZStack {
            stageLayers
                .modifier(
                    GardenMoving(
                        move: .shake, startedAt: pull.jolt.shakenAt,
                        scale: pull.jolt.shakeStrength
                    )
                )
            if pull.harvest == nil {
                if !pull.hasGrabbed {
                    GardenArrow(setting: setting, ceiling: header)
                }
                zone
            }
            nameLayer
            chrome
        }
        .onAppear { pull.jolt.isStill = setting.isCalm }
        .onChange(of: setting.isCalm) { _, isCalm in pull.jolt.isStill = isCalm }
        .task(id: isFlying) {
            guard isFlying, await Task.pause(seconds: GardenFeel.nameSeconds) else { return }
            pull.showName()
        }
        .onChange(of: isNamed) { _, isNamed in
            guard isNamed, let harvest = pull.harvest else { return }
            UIAccessibility.post(
                notification: .announcement, argument: GardenText.harvestSpoken(harvest)
            )
        }
    }

    private var places: GardenPlaces { setting.places }

    /// 標題那一列的下緣再空一點：名字、箭頭最高只能到這裡。
    private var header: CGFloat {
        setting.insets.top + RencanLayout.tapTarget + RencanLayout.groupSpacing
    }

    /// 名字那一塊的上緣。
    private var nameTop: CGFloat { max(header, places.y(Metrics.nameTop)) }

    /// 跳出來之後站在哪（正中間的高度）。分頁列把場景往上抬了，矮的螢幕上照稿子站會頂到名字，
    /// 這時整隻往下讓到名字下面；螢幕夠高就是稿子上的位置。
    private var outMiddle: CGFloat {
        let canvas = GardenArtTable.canvas
        let height = Metrics.outWidth * places.scale * canvas.height / canvas.width
        return max(places.y(Metrics.outMiddle), nameTop + Metrics.nameRoom + height / 2)
    }

    private var isFlying: Bool {
        if case .flying = pull.step { return true }
        return false
    }

    private var isNamed: Bool { pull.harvest != nil && !isFlying }

    // MARK: 會晃的那幾層

    private var stageLayers: some View {
        ZStack {
            GardenBackdrop(art: setting.art, places: places, isNight: false)
            rays
            if let harvest = pull.harvest {
                GardenMound(
                    setting: setting, soil: bed.soil, squashedAt: pull.jolt.squashedAt
                )
                GardenDirtLayer(setting: setting, soil: bed.soil, jolt: pull.jolt)
                popped(harvest.sprout)
            } else {
                buried
                GardenMound(setting: setting, soil: bed.soil, stretch: pull.stretch)
                GardenDirtLayer(setting: setting, soil: bed.soil, jolt: pull.jolt)
            }
        }
    }

    /// 土裡的身體與手抓的葉子，土面以下看不到。
    private var buried: some View {
        let sprout = GardenEngine.preview(towers.progress, bed: bed)
        let width = GardenGround.bodyWidth * places.scale
        let unit = width / GardenArtTable.canvas.width
        let hidden = GardenArtTable.kind(of: sprout)?.pullTop ?? 0
        let top = sprout.monster == nil ? hidden : Metrics.monsterTop
        let middle = GardenArtTable.canvas.height / 2 - top
        return ZStack {
            GardenCreature(art: setting.art, sprout: sprout, width: width, hasTop: false)
                .position(
                    x: places.x(GardenGround.center),
                    y: places.y(GardenGround.line - pull.lift) + middle * unit
                )
            GardenLeaf(
                setting: setting, soil: bed.soil, lift: pull.lift, stretch: pull.stretch,
                moveAt: setting.isCalm ? nil : pull.grabbedAt, move: .wiggle
            )
        }
        .frame(width: places.size.width, height: places.y(GardenGround.line))
        .clipped()
        .frame(width: places.size.width, height: places.size.height, alignment: .top)
    }

    private func popped(_ sprout: GardenSprout) -> some View {
        GardenCreature(
            art: setting.art, sprout: sprout, width: Metrics.outWidth * places.scale
        )
        .modifier(GardenMoving(move: .pop, startedAt: pull.poppedAt, scale: places.scale))
        .position(x: places.x(GardenGround.center), y: outMiddle)
    }

    private var rays: some View {
        ZStack {
            if isNamed {
                // 星芒跟著那一隻走，照稿子比牠的正中間高一點
                GardenRays(
                    setting: setting,
                    middle: outMiddle - (Metrics.outMiddle - Metrics.rayMiddle) * places.scale
                )
                .transition(.scale(scale: Metrics.rayScale).combined(with: .opacity))
            }
        }
        .animation(
            setting.isCalm ? nil : .easeOut(duration: Metrics.raySeconds), value: isNamed
        )
    }

    // MARK: 往上拔

    private var zone: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(dragging)
            .onChange(of: isHeld) { _, isHeld in
                if !isHeld {
                    letGo()
                }
            }
            .accessibilityElement()
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(GardenText.pullSpoken)
            .accessibilityValue(GardenText.pullTip(stage: pull.stage, remaining: remaining))
            .accessibilityAction { step() }
            .accessibilityIdentifier("garden-pull")
            .frame(width: places.size.width, height: Metrics.zoneHeight * places.scale)
            .position(
                x: places.size.width / 2,
                y: places.y(Metrics.zoneTop + Metrics.zoneHeight / 2)
            )
    }

    private var dragging: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isHeld) { _, isHeld, _ in isHeld = true }
            .onChanged { value in
                if pull.drag(to: Double(value.location.y / places.scale)) {
                    finish()
                }
            }
            .onEnded { _ in letGo() }
    }

    /// 放手彈回去。只點沒拉就說怎麼拉；自動測試點一下算拔一下。
    private func letGo() {
        guard pull.release() else { return }
        if UITestSupport.isUITest {
            step()
        } else if pull.stage == 0 {
            pull.showHint()
        }
    }

    /// 不用拖的那一條路：按一下算一下。
    private func step() {
        let motion: Animation? = setting.isCalm ? nil : .snappy(duration: GardenFeel.stepSeconds)
        let isOut = withAnimation(motion) { pull.tug() }
        if isOut {
            finish()
        }
    }

    private func finish() {
        // 先擋住換畫面：存檔之後這一塊就不在能拔的裡面了
        isHolding = true
        guard let harvest = towers.pick(bed) else {
            pull = GardenPull()
            pull.jolt.isStill = setting.isCalm
            onGone()
            return
        }
        pull.pop(harvest)
    }

    // MARK: 字

    private var nameLayer: some View {
        VStack {
            if isNamed, let harvest = pull.harvest {
                GardenNameTag(harvest: harvest)
                    .transition(.scale(scale: Metrics.nameScale).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(.top, nameTop)
        .padding(.horizontal, RencanLayout.screenMargin)
        .allowsHitTesting(false)
        .animation(
            setting.isCalm ? nil : .bouncy(duration: Metrics.nameSeconds), value: isNamed
        )
    }

    private var chrome: some View {
        // 拔出來之後底下只放「放進園子」，「打關主」先收起來
        GardenChrome(
            setting: setting, title: GardenText.title, tip: tip, showsFight: pull.harvest == nil
        ) {
            if isNamed {
                Button(GardenText.keep, action: onKeep)
                    .buttonStyle(GardenButtonStyle())
                    .accessibilityIdentifier("garden-keep")
            }
        }
    }

    private var tip: String {
        guard pull.harvest == nil else { return "" }
        guard !pull.needsHint else { return GardenText.dragHint }
        return GardenText.pullTip(stage: pull.stage, remaining: remaining)
    }
}

// MARK: 箭頭、星芒

/// 往上的箭頭，抓過一次就收起來。
private struct GardenArrow: View {
    let setting: GardenSetting
    /// 標題那一列到哪：矮的螢幕上照稿子放會頂到它，就往下讓，往上飄到最高也不超過
    let ceiling: CGFloat

    var body: some View {
        let places = setting.places
        let half = Metrics.arrowSize.height / 2
        let middle = max(
            places.y(Metrics.arrowTop + half), ceiling + CGFloat(Metrics.arrowRise) + half
        )
        TimelineView(
            .animation(
                minimumInterval: Metrics.frameSeconds,
                paused: setting.isCalm || !setting.isPlaying
            )
        ) { timeline in
            ZStack {
                line(Color.rencan.towerOutline, width: Metrics.arrowEdge)
                line(Color.rencan.towerInk, width: Metrics.arrowLine)
            }
            .offset(y: rise(at: timeline.date))
        }
        .frame(width: Metrics.arrowSize.width, height: Metrics.arrowSize.height)
        .position(x: places.x(GardenGround.center), y: middle)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func rise(at date: Date) -> Double {
        guard !setting.isCalm else { return 0 }
        let turns = date.timeIntervalSinceReferenceDate / Metrics.arrowSeconds
        return -Metrics.arrowRise * (1 - cos(turns * 2 * Double.pi)) / 2
    }

    private func line(_ ink: Color, width: CGFloat) -> some View {
        GardenArrowShape()
            .stroke(ink, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}

/// 稿子上 44×60 的箭頭：一根直線、一個尖。
private struct GardenArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        TowerPath.path("M22 54L22 10M6 26L22 8L38 26")
            .offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// 名字後面的星芒，很慢地轉。
private struct GardenRays: View {
    let setting: GardenSetting
    /// 正中間在螢幕上的高度
    let middle: CGFloat

    var body: some View {
        let places = setting.places
        let radius = Metrics.rayOuter * places.scale
        let ink = Color.rencan.cardBase
        TimelineView(
            .animation(
                minimumInterval: Metrics.frameSeconds,
                paused: setting.isCalm || !setting.isPlaying
            )
        ) { timeline in
            GardenRayShape()
                .fill(
                    RadialGradient(
                        colors: [ink.opacity(Metrics.rayOpacity), ink.opacity(0)],
                        center: .center, startRadius: Metrics.rayInner * places.scale,
                        endRadius: radius
                    )
                )
                .rotationEffect(turn(at: timeline.date))
        }
        .frame(width: radius * 2, height: radius * 2)
        .position(x: places.x(GardenGround.center), y: middle)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func turn(at date: Date) -> Angle {
        guard !setting.isCalm else { return .zero }
        let turns = date.timeIntervalSinceReferenceDate / Metrics.rayTurnSeconds
        return .degrees(turns.truncatingRemainder(dividingBy: 1) * 360)
    }
}

private struct GardenRayShape: Shape {
    func path(in rect: CGRect) -> Path {
        let middle = CGPoint(x: rect.midX, y: rect.midY)
        let slice = 360 / Double(Metrics.rayCount * 2)
        var path = Path()
        for index in 0..<Metrics.rayCount {
            let start = Double(index) * slice * 2
            path.move(to: middle)
            path.addArc(
                center: middle, radius: rect.width / 2, startAngle: .degrees(start),
                endAngle: .degrees(start + slice), clockwise: false
            )
            path.closeSubpath()
        }
        return path
    }
}
