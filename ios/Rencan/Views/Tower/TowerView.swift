import RencanCore
import SwiftUI

/// 戰場整頁的版面常數。
private enum Metrics {
    static let cardSeconds: Double = 0.25
    static let signSeconds: Double = 0.3
    static let signEdge: CGFloat = 4
    static let signCorner: CGFloat = 12
    /// 木牌離上面那一塊多遠
    static let signGap: CGFloat = 20
    /// 上面的資訊離安全區多遠
    static let topGap: CGFloat = 4
    /// 震一下：來回幾步，每步走到震幅的幾成；上下只有左右的六成
    static let shakeStepSeconds: Double = 0.043
    static let shakeRise: Double = -0.6
    static let space = "tower"
}

/// 妖怪廚房（全螢幕，2026-12-22 改成放置打怪，同一天再照網頁稿改成練幾組就有幾發大招）：妖怪站
/// 正中間，小怪不按也會自動打；關主只吃大招，點下面的圓圈丟。
/// 開著的時候照拍子打（TowerStage），離開、進背景、打開洞府就停，那段時間回來一次算完。
struct TowerView: View {
    @Environment(TowerCenter.self) private var towers
    let digest: Digest
    @State private var stage: TowerStage?

    var body: some View {
        ZStack {
            Color.rencan.towerPlate.ignoresSafeArea()
            if let stage {
                TowerScreen(stage: stage, digest: digest)
            }
        }
        .statusBarHidden()
        .onAppear {
            if stage == nil {
                stage = TowerStage(digest: digest, towers: towers)
            }
        }
    }
}

private struct TowerScreen: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let stage: TowerStage
    let digest: Digest
    @State private var arena = CGRect.zero
    @State private var isShopOpen = false
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let height = proxy.size.height + insets.top + insets.bottom
            layers(size: CGSize(width: proxy.size.width, height: height), insets: insets)
                .ignoresSafeArea()
        }
        .modifier(TowerTestFrame())
        .sheet(isPresented: $isShopOpen) {
            TowerShopView()
                .presentationDragIndicator(.visible)
        }
        .task(id: isFighting) { await fight() }
        .task(id: artID) { await loadArt() }
        .onChange(of: digest) { _, latest in stage.update(digest: latest) }
        .onChange(of: scenePhase) { _, _ in
            isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: isCalm) { _, isCalm in
            stage.show.isStill = isCalm || UITestSupport.isUITest
        }
        .onDisappear {
            stage.suspend()
            stage.show.releaseArt()
        }
    }

    /// 現在有沒有在打：app 在前景、沒打開洞府。
    private var isFighting: Bool { scenePhase == .active && !isShopOpen }

    /// 畫面有沒有在走：不在前景、開著洞府、自動測試就停住。
    private var isPlaying: Bool { isFighting && !UITestSupport.isUITest }
    /// 減少動態、低耗電：東西都不動，只有傷害數字照跳。
    private var isCalm: Bool { reduceMotion || isLowPower }

    /// 換了境界、練了新的一門，就要多讀圖。
    private var artID: [String] {
        let realm = digest.realm.map { String($0.standing.realmIndex) } ?? ""
        return [realm] + digest.moveCards.filter(\.hasRecords).map(\.move.key.rawValue)
    }

    private func loadArt() async {
        await stage.show.loadArt(digest: digest, swing: stage.swing)
        #if DEBUG
            if UITestSupport.towerScene == .skill {
                await stage.freezeAtSkill(MoveKey.allCases[0])
            }
        #endif
    }

    private func tapMonster() {
        #if DEBUG
            if let shown = stage.shownSkill {
                let index = (MoveKey.allCases.firstIndex(of: shown) ?? 0) + 1
                let next = MoveKey.allCases[index % MoveKey.allCases.count]
                Task { await stage.freezeAtSkill(next) }
                return
            }
        #endif
        stage.tapMonster()
    }

    private func fight() async {
        guard isFighting else {
            stage.suspend()
            return
        }
        stage.show.isStill = isCalm || UITestSupport.isUITest
        stage.resume()
        #if DEBUG
            if let scene = UITestSupport.towerScene {
                stage.jump(to: scene)
            }
        #endif
        // 自動測試不走時間：畫面一直在變，XCUITest 每個動作前等 app 閒下來會等不到。
        guard !UITestSupport.isUITest else { return }
        await stage.run()
    }

    private func layers(size: CGSize, insets: EdgeInsets) -> some View {
        let places = TowerPlaces(arena: arena, size: size)
        return ZStack(alignment: .top) {
            if arena.height > 0 {
                Group {
                    TowerBackdrop(
                        zone: stage.battle.shownProgress.zone, floorY: places.floorY, size: size
                    )
                    TowerField(
                        stage: stage, places: places, isPlaying: isPlaying, isCalm: isCalm
                    )
                }
                .modifier(
                    TowerShaking(count: stage.show.shakeCount, strength: stage.show.shakeStrength)
                )
            }
            VStack(spacing: 0) {
                TowerHud(
                    battle: stage.battle, target: stage.shownTarget, cells: stage.shownCells,
                    flashedCells: stage.show.flashedCells,
                    onBack: { flow.isTowerOpen = false },
                    onShop: { isShopOpen = true }
                )
                .padding(.top, insets.top + Metrics.topGap)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                arenaSpace(places)
                bottom(insets: insets)
            }
            cardOverlay(insets: insets)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: Metrics.cardSeconds), value: stage.card)
        .frame(width: size.width, height: size.height)
        .clipped()
        .coordinateSpace(name: Metrics.space)
    }

    @ViewBuilder
    private func cardOverlay(insets: EdgeInsets) -> some View {
        if let card = stage.card {
            TowerCardOverlay(
                card: card, progress: stage.battle.progress, trainDays: digest.trainDays,
                onClose: { stage.closeCard() }
            )
            .padding(.top, insets.top)
            .padding(.bottom, insets.bottom)
            .transition(.opacity)
        }
    }

    // MARK: 中間那塊空地

    /// 上面的資訊與下面的按鈕之間：量出來給戰場排位置，上面放點妖怪的範圍、木牌。
    private func arenaSpace(_ places: TowerPlaces) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(Metrics.space))
            } action: { frame in
                arena = frame
            }
            .overlay(alignment: .top) {
                Button {
                    tapMonster()
                } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: places.monsterSize, height: places.monsterSize)
                .offset(y: places.floorY - places.monsterSize - arena.minY)
                .accessibilityLabel(monsterSpoken)
                .accessibilityValue(healthSpoken)
                .accessibilityHint(isBoss ? TowerText.bossHint : TowerText.tapHint)
                .accessibilityIdentifier("tower-monster")
            }
            .overlay(alignment: .top) {
                if stage.battle.isBossEntering {
                    sign
                }
            }
            .background(alignment: .top) { artMark }
            .animation(
                reduceMotion ? nil : .bouncy(duration: Metrics.signSeconds),
                value: stage.battle.isBossEntering
            )
    }

    private var isBoss: Bool { stage.shownTarget.isBoss }

    private var monsterSpoken: String {
        TowerText.targetSpoken(stage.shownTarget, progress: stage.battle.shownProgress)
    }

    private var healthSpoken: String {
        isBoss ? TowerText.cellsLeft(stage.shownCells) : TowerText.healthSpoken(stage.battle)
    }

    /// 關主登場的木牌。
    private var sign: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.signCorner)
        return VStack(spacing: 0) {
            Text(TowerText.bossSign)
                .font(RencanType.footnote.weight(.semibold))
            Text(stage.battle.target.name)
                .font(RencanType.realmHeader)
        }
        .foregroundStyle(Color.rencan.cardBase)
        .padding(.horizontal, RencanLayout.sectionSpacing)
        .padding(.vertical, RencanLayout.itemSpacing)
        .background(Color.rencan.towerSign, in: shape)
        .overlay(shape.strokeBorder(Color.rencan.towerSignEdge, lineWidth: Metrics.signEdge))
        .padding(.top, Metrics.signGap)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("tower-boss-sign")
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    /// UI 測試用：停在打中那一刻時，讓測試知道這一境的逐格圖共幾格、停在哪一門的特效。
    @ViewBuilder private var artMark: some View {
        if stage.frozenAt != nil, let clips = stage.show.clips {
            Color.clear
                .frame(width: RencanLayout.tapTarget, height: RencanLayout.tapTarget)
                .accessibilityElement()
                .accessibilityLabel(
                    "\(clips.attack.count + clips.idle.count) 格"
                        + (stage.shownSkill?.rawValue ?? "")
                )
                .accessibilityIdentifier("tower-hero-frames")
        }
    }

    // MARK: 下面那一塊

    private func bottom(insets: EdgeInsets) -> some View {
        let progress = stage.battle.shownProgress
        let room = TowerCharges.roomToday(progress, today: digest.today)
        return TowerControls(
            slots: TowerReporter.slots(progress), isBoss: isBoss,
            tip: TowerText.tip(progress, isBoss: isBoss, roomToday: room),
            onThrow: { stage.throwCharge($0) }, onLog: openLog
        )
        .padding(.bottom, max(RencanLayout.groupSpacing, insets.bottom))
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// 收掉戰場，收完再開記一筆；存好或取消都會回到這裡（AppFlow.openLogAfterTower）。
    private func openLog() {
        stage.closeCard()
        flow.openLogAfterTower()
    }
}

/// 震一下的進度：這一刻在震幅的幾成，正的往右。
private struct TowerShakeStep {
    var share: Double = 0
}

/// 打中關主、關主落地時整個戰場左右晃幾下（0.26 秒）。後面墊的是深棕色，露出來的邊不顯眼。
/// 減少動態、低耗電時 TowerShow 不會加 count，這裡就不動。
private struct TowerShaking: ViewModifier {
    let count: Int
    let strength: Double

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: TowerShakeStep(), trigger: count) { view, step in
            view.offset(
                x: strength * step.share, y: strength * step.share * Metrics.shakeRise
            )
        } keyframes: { _ in
            KeyframeTrack(\.share) {
                LinearKeyframe(1, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(-1, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0.7, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(-0.6, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0.3, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0, duration: Metrics.shakeStepSeconds)
            }
        }
    }
}

/// UI 測試用：帶 -rencanTowerSmall 時把整頁框成 375×667，在大手機的模擬器上看小螢幕的排法。
private struct TowerTestFrame: ViewModifier {
    func body(content: Content) -> some View {
        if let size = UITestSupport.towerFrame {
            content.frame(width: size.width, height: size.height)
        } else {
            content
        }
    }
}

/// 疊在戰場上的表單（洞府）最上面那一列：左邊「關閉」、中間標題。
/// 跟 SheetHeader 同一個長相，但只收掉自己這一層，不動 flow.sheet。
struct TowerPanelHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String

    var body: some View {
        ZStack {
            Text(title)
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button(TowerText.close) {
                    dismiss()
                }
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.strong)
                .frame(minHeight: RencanLayout.tapTarget)
                .accessibilityIdentifier("tower-panel-close")
                Spacer()
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.sectionSpacing)
        .padding(.bottom, RencanLayout.itemSpacing)
    }
}
