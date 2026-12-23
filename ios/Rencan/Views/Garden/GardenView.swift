import RencanCore
import SwiftUI

/// 園子整頁的版面常數。
private enum Metrics {
    static let capsuleOpacity: Double = 0.8
    static let capsuleHeight: CGFloat = 36
    static let topGap: CGFloat = 4
    static let margin: CGFloat = 16
    static let tipShadow: CGFloat = 3
    /// 開著的時候隔多久看一次是不是過了早上 5 點
    static let checkSeconds: Double = 60
    static let sceneSeconds: Double = 0.25
    static let pressedScale: CGFloat = 0.96
    static let pressSeconds: Double = 0.15
}

/// 園子現在是哪一種樣子。
enum GardenScene: Equatable {
    case yard
    /// 睡著了。dives 是從戰場按「去睡覺」過來的，先播鑽進土裡
    case night(GardenBed, dives: Bool)
    case morning(GardenBed)

    /// 換一塊土、換一種樣子就是新的一頁，拔到一半的狀態不會帶過去。
    var id: String {
        switch self {
        case .yard:
            return "yard"
        case .night(let bed, let dives):
            // 已經在看這塊土、又從戰場按去睡覺回來：要當成新的一頁，鑽進土裡才會從頭播
            return "night-" + bed.day + (dives ? "-dive" : "")
        case .morning(let bed):
            return "morning-" + bed.day
        }
    }
}

/// 從園子疊上來的表單。
private enum GardenSheet: Identifiable {
    case dex
    /// 換土的是哪一塊
    case soil(GardenBed)

    var id: String {
        switch self {
        case .dex:
            return "dex"
        case .soil(let bed):
            return "soil-" + bed.day
        }
    }
}

/// 三種樣子都要用的：圖、位置、現在能不能動。
struct GardenSetting {
    let art: GardenArt
    let places: GardenPlaces
    let insets: EdgeInsets
    /// 減少動態、低耗電、自動測試：東西都不動
    let isCalm: Bool
    /// 在前景，上面沒有疊表單、沒有蓋著戰場
    let isPlaying: Bool
}

/// 園子（分頁列第二格的那一頁；2026-12-23 介面重排前是全螢幕蓋版）：練完種下、隔天早上來拔。
/// 平常看到人蔘精跟拔過的小人蔘；有能拔的就直接是土堆，一塊一塊拔；從戰場按「去睡覺」過來是晚上。
/// 分頁列浮在這一頁上面，所以整個場景與底下的按鈕都往上讓出它蓋住的那一條（GardenPlaces.lift）。
/// 哪天該長、能不能拔、拔到哪一隻都是 RencanCore 算的，存檔在 TowerCenter。
struct GardenView: View {
    @Environment(TowerCenter.self) private var towers
    @Environment(AppFlow.self) private var flow
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let digest: Digest
    @State private var art = GardenArt()
    @State private var beds: [GardenBed] = []
    @State private var scene: GardenScene?
    /// 拔出來了、還沒按「放進園子」：這時候不換畫面
    @State private var isHolding = false
    /// 剛放進園子的那隻什麼時候開始往下掉
    @State private var droppedAt: Date?
    @State private var sheet: GardenSheet?
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        ZStack {
            Color.rencan.towerPlate.ignoresSafeArea()
            GeometryReader { proxy in
                let insets = proxy.safeAreaInsets
                let height = proxy.size.height + insets.top + insets.bottom
                page(size: CGSize(width: proxy.size.width, height: height), insets: insets)
                    .ignoresSafeArea()
            }
        }
        // 晚上天空是暗的，狀態列的字會看不到
        .statusBarHidden()
        .sheet(item: $sheet) { panel($0) }
        .onAppear { refresh(digest) }
        .onChange(of: digest) { _, latest in refresh(latest) }
        // 這一頁可能早就在戰場底下了：戰場收完才輪到播鑽進土裡，不能只靠 onAppear
        .onChange(of: flow.wantsDive) { _, wantsDive in
            if wantsDive {
                refresh(digest)
            }
        }
        .task(id: scenePhase) { await watchClock() }
        .task(id: artNames) { await art.load(artNames) }
        .onDisappear {
            art.release()
            // 還沒播就離開園子的，下次進來不補播
            flow.wantsDive = false
        }
    }

    private var isCalm: Bool { reduceMotion || isLowPower || UITestSupport.isUITest }

    /// 在前景，上面沒有疊表單、也沒有蓋著戰場（戰場開著時這一頁還在底下，不用白白重畫）
    private var isPlaying: Bool {
        scenePhase == .active && sheet == nil && flow.sheet == nil && !flow.isTowerOpen
    }

    private func page(size: CGSize, insets: EdgeInsets) -> some View {
        // 分頁列蓋住的那一條：它讓出來的高度加上底部留白
        let lift = RencanTabBar.clearance(safeAreaBottom: insets.bottom) + insets.bottom
        let setting = GardenSetting(
            art: art, places: GardenPlaces(size: size, lift: lift), insets: insets,
            isCalm: isCalm, isPlaying: isPlaying
        )
        return ZStack {
            if let scene {
                content(scene, setting)
                    .id(scene.id)
                    .transition(.opacity)
            }
        }
        .animation(isCalm ? nil : .smooth(duration: Metrics.sceneSeconds), value: scene?.id)
        .frame(width: size.width, height: size.height)
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("garden-page")
    }

    @ViewBuilder
    private func content(_ scene: GardenScene, _ setting: GardenSetting) -> some View {
        switch scene {
        case .yard:
            GardenYard(
                setting: setting, bed: waitingBed, today: DayStamp.today, droppedAt: droppedAt,
                onDex: { sheet = .dex }, onBed: openBed
            )
        case .night(let bed, let dives):
            GardenNight(
                setting: setting, bed: bed, today: DayStamp.today, dives: dives,
                hasRipe: beds.contains(where: \.isRipe),
                onSoil: { sheet = .soil(bed) }, onLeave: leaveNight
            )
        case .morning(let bed):
            GardenMorning(
                setting: setting, bed: bed, remaining: beds.filter(\.isRipe).count,
                isHolding: $isHolding, onKeep: keep, onGone: startOver
            )
        }
    }

    @ViewBuilder
    private func panel(_ sheet: GardenSheet) -> some View {
        switch sheet {
        case .dex:
            GardenDexView()
        case .soil(let bed):
            GardenSoilView(bed: bed) { soil in
                towers.chooseSoil(day: bed.day, soil: soil)
                refresh(digest)
            }
        }
    }

    // MARK: 現在該看到什麼

    /// 還不能拔的那一塊；過了半夜又記一筆會有兩塊，看新的那一塊。
    private var waitingBed: GardenBed? { beds.last { !$0.isRipe } }

    /// 回到前景重算一次；開著的時候每分鐘看一次，過了早上 5 點就換成可以拔的土。
    private func watchClock() async {
        guard scenePhase == .active else { return }
        isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        repeat {
            refresh(digest)
        } while await Task.pause(seconds: Metrics.checkSeconds)
    }

    private func refresh(_ digest: Digest) {
        guard !isHolding else { return }
        let latest = towers.beds(digest: digest, now: Date())
        if latest != beds {
            beds = latest
        }
        // 讀到就收掉，看到一半離開的話下次不會再播一次
        let wantsDive = flow.wantsDive
        flow.wantsDive = false
        let next = nextScene(wantsDive: wantsDive)
        if next != scene {
            scene = next
        }
    }

    /// 剛按「去睡覺」的先看牠鑽進土裡，再來才是能拔的、舊的先拔，都沒有就是園子。
    private func nextScene(wantsDive: Bool) -> GardenScene {
        if wantsDive, let waitingBed {
            return .night(waitingBed, dives: true)
        }
        if case .night(let shown, let dives) = scene {
            let same = beds.first { $0.day == shown.day && !$0.isRipe }
            if let same {
                return .night(same, dives: dives)
            }
        }
        return beds.first(where: \.isRipe).map(GardenScene.morning) ?? .yard
    }

    private func openBed() {
        guard let waitingBed else { return }
        droppedAt = nil
        scene = .night(waitingBed, dives: false)
    }

    private func leaveNight() {
        scene = nil
        refresh(digest)
    }

    /// 放進園子。還有能拔的就接下一塊，沒有就回園子，剛拔到的那隻從上面掉下來。
    private func keep() {
        isHolding = false
        droppedAt = isCalm ? nil : Date()
        refresh(digest)
    }

    /// 這一塊已經不能拔了（例如紀錄剛被刪掉）：重算一次。
    private func startOver() {
        isHolding = false
        scene = nil
        refresh(digest)
    }

    // MARK: 圖

    /// 現在這一頁與下一頁會用到的圖。園子裡的先讀好，放進園子時才不會空一下。
    private var artNames: [String] {
        var names = [GardenArtName.yard]
        if let bed = shownBed {
            let sprout = GardenEngine.preview(towers.progress, bed: bed)
            names += [GardenArtName.mound(bed.soil), GardenArtName.top(bed.soil)]
            names += GardenArtName.parts(of: sprout)
        }
        if case .night = scene {
            names.append(GardenArtName.moon)
        }
        names += GardenYard.shownSprouts(towers.progress).flatMap(GardenArtName.parts)
        return names
    }

    private var shownBed: GardenBed? {
        switch scene {
        case .night(let bed, _), .morning(let bed):
            return bed
        case .yard, nil:
            return waitingBed
        }
    }
}

/// 三種樣子共用的外框：上面標題與圖鑑，下面一行字、這一頁自己的按鈕、最底下固定的「打關主」。
/// 中間空著，手指點得到後面的東西。下緣停在分頁列讓出來的那條線上，離加號 8、離分頁列上緣 24。
struct GardenChrome<Bottom: View>: View {
    let setting: GardenSetting
    let title: String
    let tip: String
    /// 圖鑑拔到幾種；nil 是這一頁不放圖鑑
    var found: Int?
    var onDex: () -> Void = {}
    /// 最底下放不放「打關主」。剛拔出來、等著按「放進園子」的那一刻不放
    var showsFight = true
    @ViewBuilder let bottom: () -> Bottom

    var body: some View {
        VStack(spacing: 0) {
            topRow
                .padding(.top, setting.insets.top + Metrics.topGap)
            Spacer(minLength: RencanLayout.groupSpacing)
            VStack(spacing: RencanLayout.groupSpacing) {
                // 沒有字時留一個空格，按鈕才不會上下跳
                Text(tip.isEmpty ? " " : tip)
                    .font(RencanType.callout)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .shadow(color: Color.rencan.towerPlate, radius: Metrics.tipShadow)
                    .accessibilityHidden(tip.isEmpty)
                    .accessibilityIdentifier("garden-tip")
                bottom()
                if showsFight {
                    GardenFightBar()
                }
            }
            .padding(.bottom, setting.places.lift)
        }
        .foregroundStyle(Color.rencan.towerInk)
        .padding(.horizontal, Metrics.margin)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// 沒有圖鑑鈕的那幾頁也留 44 高，下面的東西（箭頭、名字）才算得出這一列到哪。
    private var topRow: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Text(title)
                .font(RencanType.towerPlace)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .modifier(GardenCapsule())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("garden-title")
            Spacer(minLength: 0)
            if let found {
                dexButton(found)
            }
        }
        .frame(minHeight: RencanLayout.tapTarget)
    }

    private func dexButton(_ found: Int) -> some View {
        Button(action: onDex) {
            Text(GardenText.found(found))
                .font(RencanType.callout)
                .lineLimit(1)
                .fixedSize()
                .modifier(GardenCapsule())
                .frame(minHeight: RencanLayout.tapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(GardenText.foundSpoken(found))
        .accessibilityIdentifier("garden-dex")
    }
}

/// 壓在天空上的深色膠囊，白字才讀得到。
struct GardenCapsule: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, RencanLayout.groupSpacing)
            .frame(minHeight: Metrics.capsuleHeight)
            .background(
                Color.rencan.towerPlate.opacity(Metrics.capsuleOpacity), in: Capsule()
            )
    }
}

/// 園子下面的大按鈕：主要的金棕底，次要的米白底。
struct GardenButtonStyle: ButtonStyle {
    var isPrimary = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RencanType.headline)
            .foregroundStyle(isPrimary ? Color.rencan.towerInk : Color.rencan.cardText)
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .padding(.horizontal, RencanLayout.itemSpacing)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.buttonHeight)
            .background(
                isPrimary ? Color.rencan.cardTitle : Color.rencan.cardBase,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .scaleEffect(configuration.isPressed ? Metrics.pressedScale : 1)
            .animation(.snappy(duration: Metrics.pressSeconds), value: configuration.isPressed)
    }
}
