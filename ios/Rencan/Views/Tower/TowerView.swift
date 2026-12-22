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
    static let space = "tower"
}

/// 打關主（全螢幕，記完一筆就進來；2026-12-23 小怪、靈石、洞府都拿掉了）：關主站正中間，只吃大招，
/// 點下面的圓圈丟。沒有大招時牠照樣站著，血留著下次接著打；丟完按「去睡覺」回園子。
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
    /// 按了「去睡覺」但關主剛倒，先看完打贏的卡再走
    @State private var wantsSleep = false
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let height = proxy.size.height + insets.top + insets.bottom
            layers(size: CGSize(width: proxy.size.width, height: height), insets: insets)
                .ignoresSafeArea()
        }
        .modifier(TowerTestFrame())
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

    private var isFighting: Bool { scenePhase == .active }

    /// 畫面有沒有在走：不在前景、自動測試就停住。
    private var isPlaying: Bool { isFighting && !UITestSupport.isUITest }
    /// 減少動態、低耗電：東西都不動，只有打掉幾格照跳。
    private var isCalm: Bool { reduceMotion || isLowPower }

    /// 換了境界、練了新的一門，就要多讀圖。
    private var artID: [String] {
        let realm = digest.realm.map { String($0.standing.realmIndex) } ?? ""
        return [realm] + digest.moveCards.filter(\.hasRecords).map(\.move.key.rawValue)
    }

    private func loadArt() async {
        await stage.show.loadArt(digest: digest, swing: stage.swing)
        #if DEBUG
            switch UITestSupport.towerScene {
            case .skill:
                await stage.freezeAtSkill(MoveKey.allCases[0])
            case .hit:
                await stage.freezeAtHit()
            default:
                break
            }
        #endif
    }

    /// 平常點關主沒有反應；UI 測試停在一門的特效時，點了換下一門。
    private func tapMonster() {
        #if DEBUG
            guard let shown = stage.shownSkill else { return }
            let index = (MoveKey.allCases.firstIndex(of: shown) ?? 0) + 1
            let next = MoveKey.allCases[index % MoveKey.allCases.count]
            Task { await stage.freezeAtSkill(next) }
        #endif
    }

    private func fight() async {
        guard isFighting else {
            stage.suspend()
            return
        }
        stage.show.isStill = isCalm || UITestSupport.isUITest
        stage.resume()
        #if DEBUG
            if UITestSupport.isUITest {
                stage.jump(to: UITestSupport.towerScene)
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
                    battle: stage.battle, cells: stage.shownCells,
                    flashedCells: stage.show.flashedCells, onBack: { flow.closeTower() }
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
                card: card, progress: stage.battle.progress, onClose: { closeCard() }
            )
            .padding(.top, insets.top)
            .padding(.bottom, insets.bottom)
            .transition(.opacity)
        }
    }

    // MARK: 中間那塊空地

    /// 上面的資訊與下面的按鈕之間：量出來給戰場排位置，上面放旁白唸關主的範圍、木牌。
    private func arenaSpace(_ places: TowerPlaces) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(Metrics.space))
            } action: { frame in
                arena = frame
            }
            .overlay(alignment: .top) {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { tapMonster() }
                    .frame(width: places.monsterSize, height: places.monsterSize)
                    .accessibilityElement()
                    .accessibilityLabel(monsterSpoken)
                    .accessibilityValue(TowerText.cellsLeft(stage.shownCells))
                    .accessibilityHint(TowerText.bossHint)
                    .accessibilityIdentifier("tower-monster")
                    .offset(y: places.floorY - places.monsterSize - arena.minY)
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

    private var monsterSpoken: String {
        TowerText.targetSpoken(stage.battle.target, progress: stage.battle.shownProgress)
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
            slots: TowerReporter.slots(progress),
            tip: TowerText.tip(progress, roomToday: room),
            onThrow: { stage.throwCharge($0) }, onSleep: goToSleep, onLog: openLog
        )
        .padding(.bottom, max(RencanLayout.groupSpacing, insets.bottom))
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// 去睡覺。還在播的大招先收尾，剛好打倒關主的話讓人看完那張卡再走。
    private func goToSleep() {
        stage.finishThrows()
        guard stage.card == nil else {
            wantsSleep = true
            return
        }
        // 先存好再換頁：園子一出現就會讀同一份進度
        stage.suspend()
        flow.goToSleep()
    }

    private func closeCard() {
        stage.closeCard()
        if wantsSleep {
            goToSleep()
        }
    }

    /// 收掉戰場，收完再開記一筆；存好或取消都會回到這裡（AppFlow.openLogAfterTower）。
    private func openLog() {
        stage.closeCard()
        flow.openLogAfterTower()
    }
}

/// UI 測試用：帶 -rencanTowerSmall 時把整頁框成 375×667，在大手機的模擬器上看小螢幕的排法。
/// 打關主與園子兩頁都套這個。
struct TowerTestFrame: ViewModifier {
    func body(content: Content) -> some View {
        if let size = UITestSupport.towerFrame {
            content.frame(width: size.width, height: size.height)
        } else {
            content
        }
    }
}

/// 掛在三頁那一層的全螢幕遊戲層：照 flow.towerPlace 切園子與打關主兩頁。
/// 進度讀不出來時要問的那一句、沒存進去時說的那一句也在這。
struct TowerCover: ViewModifier {
    @Environment(AppFlow.self) private var flow
    @Environment(TowerCenter.self) private var towers
    let digest: Digest
    /// 進度讀不出來，問要不要重新開始
    @Binding var isAskingReset: Bool

    func body(content: Content) -> some View {
        @Bindable var flow = flow
        content
            .fullScreenCover(isPresented: $flow.isTowerOpen, onDismiss: didClose) { page }
            .alert(TowerText.unreadable, isPresented: $isAskingReset) {
                Button(TowerText.restart, role: .destructive) {
                    towers.reset()
                    flow.openGarden()
                }
                Button(TowerText.keepForNow, role: .cancel) {}
            } message: {
                Text(TowerText.unreadableHint)
            }
            .onChange(of: towers.issue) {
                warnUnsaved()
            }
    }

    private var page: some View {
        Group {
            switch flow.towerPlace {
            case .garden:
                GardenView(digest: digest)
            case .fight:
                TowerView(digest: digest)
            }
        }
        // 記完直接進戰場，三頁上的小提示（破紀錄、多幾發大招）會被蓋住，這裡再放一份；
        // 倒數由三頁那一份管（FlowBanners）
        .overlay(alignment: .top) {
            if let toast = flow.toast {
                Text(toast.text)
                    .modifier(BannerStyle())
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("tower-toast")
            }
        }
    }

    private func didClose() {
        flow.towerDidClose()
        warnUnsaved()
    }

    /// 進度沒存進去。戰場開著時先不說，等收起來再說。
    private func warnUnsaved() {
        guard towers.issue == .unwritable, !flow.isTowerOpen else { return }
        flow.showToast(TowerText.unwritable)
    }
}
