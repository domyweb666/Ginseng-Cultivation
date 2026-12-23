import RencanCore
import SwiftUI

/// 園子的版面常數。位置與大小都是稿子（390×844）上的點，y 是腳踩的地方。
private enum Metrics {
    static let hero = GardenSpot(195, 640, 142)
    static let bed = GardenSpot(195, 716, 112)
    /// 拔過的站哪裡，新的先排：後面一排四個、前面一排四個
    static let spots = farSpots + nearSpots
    static let farSpots = [GardenSpot(70, 556, 92), GardenSpot(320, 552, 92)] + middleSpots
    static let middleSpots = [GardenSpot(132, 532, 84), GardenSpot(258, 530, 84)]
    static let nearSpots = [GardenSpot(62, 668, 104), GardenSpot(328, 672, 104)] + frontSpots
    static let frontSpots = [GardenSpot(120, 688, 106), GardenSpot(272, 690, 106)]
    /// 土裡有一隻時，前面中間那兩隻往旁邊讓多少
    static let bedClearance: CGFloat = 10
    /// 擺設放在籬笆上，兩根木樁中間放一件；放得下六件，只放最近拿到的
    static let decorXs: [CGFloat] = [104, 284, 44, 344, 164, 224]
    static let decorY: CGFloat = 436
    static let decorSize: CGFloat = 46
    /// 腳下的影子，照寬度的比例
    static let shadowWidth: CGFloat = 0.72
    static let shadowHeight: CGFloat = 0.14
    static let shadowOpacity: Double = 0.33
    /// 滿 100、300、500、1000 年各大一級，腳邊多一圈金光，越老圈越粗、身後越亮
    static let tierGrowth: CGFloat = 0.04
    static let ringWidth: CGFloat = 0.92
    static let ringHeight: CGFloat = 0.22
    static let ringLine: CGFloat = 1.2
    static let haloSize: CGFloat = 1.5
    static let haloOpacity: Double = 0.17
    /// 土堆的高寬比、葉子的大小
    static let bedLeafScale: CGFloat = 0.62
    static let bedTouchRatio: CGFloat = 0.8
    /// 待機：慢慢吸一口氣，腳不離地
    static let breathSeconds: Double = 2.6
    static let breathWide: Double = 0.025
    static let breathShort: Double = 0.035
    /// 每一隻差多少，才不會一起動
    static let breathShift: Double = 0.37
    static let frameSeconds: Double = 1.0 / 30
    static let callSeconds: Double = 0.25
}

/// 稿子上的一個位置：腳底中央、多寬。
private struct GardenSpot {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat

    init(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
    }

    func moved(by shift: CGFloat) -> GardenSpot {
        GardenSpot(x + shift, y, width)
    }
}

/// 園子裡站著的一隻。sprout 是 nil 的是人蔘精。
private struct GardenPet: Identifiable {
    let id: String
    let spot: GardenSpot
    let sprout: GardenSprout?
    /// 站第幾個，決定呼吸差多少
    let order: Int
    /// 那一種幾年了；人蔘精和小怪是 0
    var years = 0

    /// 多老，0 到 4
    var tier: Int { GardenEngine.ageTier(years: years) }
    var name: String { sprout.map(GardenEngine.name) ?? GardenText.hero }
    /// 點到時寫的，「大腿蔘 340 年」
    var calledName: String { years > 0 ? name + " " + GardenText.years(years) : name }
}

/// 平常的園子：人蔘精站中間，最近拔的八隻圍著牠，擺設在籬笆上。土裡有一隻在睡就畫在最前面。
struct GardenYard: View {
    @Environment(TowerCenter.self) private var towers
    @Environment(AppFlow.self) private var flow
    let setting: GardenSetting
    /// 還不能拔的那一塊
    let bed: GardenBed?
    let today: String
    let droppedAt: Date?
    let onDex: () -> Void
    let onBed: () -> Void
    /// 每一隻最近一次被點的時間
    @State private var hoppedAt: [String: Date] = [:]
    /// 剛點到誰，名字出現一下
    @State private var called: Toast?

    /// 站得下的那幾隻，新的在前。
    static func shownSprouts(_ progress: TowerProgress) -> [GardenSprout] {
        Array(progress.picked.suffix(Metrics.spots.count).reversed())
    }

    var body: some View {
        ZStack {
            GardenBackdrop(art: setting.art, places: places, isNight: false)
            decor
            ForEach(pets) { pet in
                button(pet)
            }
            if let bed {
                bedButton(bed)
            }
            GardenChrome(
                insets: setting.insets, title: GardenText.title,
                tip: GardenText.yardTip(
                    bed: bed, today: today, progress: towers.progress
                ),
                found: GardenEngine.kindsFound(towers.progress), onDex: onDex
            ) {
                buttons
            }
            callout
        }
    }

    /// 還有沒丟的大招才多一顆「打關主」：沒丟完就離開、用 Siri 記的人從這裡回戰場。
    private var buttons: some View {
        let charges = towers.progress.chargeTotal
        return HStack(spacing: RencanLayout.groupSpacing) {
            if charges > 0 {
                Button(GardenText.fight(charges)) { flow.openFight() }
                    .buttonStyle(GardenButtonStyle(isPrimary: false))
                    .accessibilityLabel(GardenText.fightSpoken(charges))
                    .accessibilityIdentifier("garden-fight")
            }
            Button(GardenText.logButton) { flow.openLogAfterTower() }
                .buttonStyle(GardenButtonStyle())
                .accessibilityIdentifier("garden-log")
        }
    }

    private var places: GardenPlaces { setting.places }
    private var scale: CGFloat { places.scale }

    // MARK: 站著的

    /// 後面的先畫，前面的才會蓋在上面。
    private var pets: [GardenPet] {
        let sprouts = Self.shownSprouts(towers.progress)
        let picked = sprouts.enumerated().map { index, sprout in
            GardenPet(
                id: "garden-pet-" + String(index), spot: spot(index), sprout: sprout,
                order: index, years: years(sprout)
            )
        }
        let hero = GardenPet(
            id: "garden-hero", spot: Metrics.hero, sprout: nil, order: Metrics.spots.count
        )
        return (picked + [hero]).sorted { $0.spot.y < $1.spot.y }
    }

    /// 小怪沒有年份。
    private func years(_ sprout: GardenSprout) -> Int {
        guard sprout.monster == nil else { return 0 }
        return GardenEngine.years(towers.progress, group: sprout.group, slot: sprout.slot)
    }

    private func spot(_ index: Int) -> GardenSpot {
        let spot = Metrics.spots[index]
        let firstFront = Metrics.spots.count - Metrics.frontSpots.count
        guard bed != nil, index >= firstFront else { return spot }
        let isLeft = spot.x < Metrics.bed.x
        return spot.moved(by: isLeft ? -Metrics.bedClearance : Metrics.bedClearance)
    }

    private func button(_ pet: GardenPet) -> some View {
        let width = pet.spot.width * scale * (1 + Metrics.tierGrowth * CGFloat(pet.tier))
        let height = width * GardenArtTable.canvas.height / GardenArtTable.canvas.width
        // 剛放進來的是第一隻；點過之後就換成跳一下
        let isDropping = pet.order == 0 && hoppedAt[pet.id] == nil && droppedAt != nil
        return Button {
            tap(pet)
        } label: {
            breathing(pet, width: width, height: height)
                .modifier(
                    GardenMoving(
                        move: isDropping ? .drop : .hop,
                        startedAt: isDropping ? droppedAt : hoppedAt[pet.id], scale: scale
                    )
                )
                .background(alignment: .bottom) { ground(width, tier: pet.tier) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pet.name)
        .accessibilityIdentifier(pet.id)
        .position(x: places.x(pet.spot.x), y: places.y(pet.spot.y) - height / 2)
    }

    private func breathing(_ pet: GardenPet, width: CGFloat, height: CGFloat) -> some View {
        let isStill = setting.isCalm || !setting.isPlaying
        return TimelineView(
            .animation(minimumInterval: Metrics.frameSeconds, paused: isStill)
        ) { timeline in
            let share = setting.isCalm ? 0 : breath(pet.order, at: timeline.date)
            figure(pet, width: width, height: height)
                .scaleEffect(
                    x: 1 + Metrics.breathWide * share, y: 1 - Metrics.breathShort * share,
                    anchor: .bottom
                )
        }
        .frame(width: width, height: height)
    }

    /// 吸到幾成，0 到 1 來回。
    private func breath(_ order: Int, at date: Date) -> Double {
        let turns = date.timeIntervalSinceReferenceDate / Metrics.breathSeconds
        let shifted = turns + Double(order) * Metrics.breathShift
        return (1 - cos(shifted * 2 * Double.pi)) / 2
    }

    @ViewBuilder
    private func figure(_ pet: GardenPet, width: CGFloat, height: CGFloat) -> some View {
        if let sprout = pet.sprout {
            GardenCreature(art: setting.art, sprout: sprout, width: width)
        } else {
            Image(GardenArtName.hero)
                .resizable()
                .scaledToFit()
                .frame(width: width, height: height, alignment: .bottom)
        }
    }

    /// 腳下的影子；滿一百年起墊一圈光。
    private func ground(_ width: CGFloat, tier: Int) -> some View {
        let gold = Color.rencan.towerCrit
        let glow = gold.opacity(Metrics.haloOpacity * Double(tier))
        let ringHeight = width * Metrics.ringHeight
        return ZStack(alignment: .bottom) {
            shadow(width)
            if tier > 0 {
                Circle()
                    .fill(EllipticalGradient(colors: [glow, glow.opacity(0)]))
                    .frame(width: width * Metrics.haloSize, height: width * Metrics.haloSize)
                Ellipse()
                    .strokeBorder(gold, lineWidth: Metrics.ringLine * CGFloat(tier))
                    .frame(width: width * Metrics.ringWidth, height: ringHeight)
                    .offset(y: ringHeight / 4)
            }
        }
    }

    private func shadow(_ width: CGFloat) -> some View {
        let height = width * Metrics.shadowHeight
        return Ellipse()
            .fill(Color.rencan.towerPlate.opacity(Metrics.shadowOpacity))
            .frame(width: width * Metrics.shadowWidth, height: height)
            .offset(y: height / 4)
    }

    private func tap(_ pet: GardenPet) {
        called = Toast(text: pet.calledName)
        guard !setting.isCalm else { return }
        hoppedAt[pet.id] = Date()
    }

    /// 點到誰，名字在上面出現一下。
    private var callout: some View {
        VStack {
            if let called {
                Text(called.text)
                    .font(RencanType.headline)
                    .foregroundStyle(Color.rencan.cardText)
                    .padding(.horizontal, RencanLayout.sectionSpacing)
                    .padding(.vertical, RencanLayout.groupSpacing)
                    .background(Color.rencan.cardBase, in: Capsule())
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, setting.insets.top + RencanLayout.tapTarget + RencanLayout.sectionSpacing)
        .padding(.horizontal, RencanLayout.screenMargin)
        .allowsHitTesting(false)
        .animation(
            setting.isCalm ? nil : .smooth(duration: Metrics.callSeconds), value: called
        )
        .task(id: called) {
            guard called != nil else { return }
            guard await Task.pause(seconds: AppFlow.toastSeconds) else { return }
            called = nil
        }
    }

    // MARK: 擺設與土

    private var decor: some View {
        let shown = towers.progress.ownedDecor.suffix(Metrics.decorXs.count).reversed()
        let side = Metrics.decorSize * scale
        return ForEach(Array(shown.enumerated()), id: \.offset) { index, code in
            TowerArt(code: code, name: decorName(code), size: side)
                .position(
                    x: places.x(Metrics.decorXs[index]), y: places.y(Metrics.decorY) - side / 2
                )
        }
    }

    private func decorName(_ code: String) -> String {
        TowerTables.decor.first { $0.code == code }?.name ?? ""
    }

    private func bedButton(_ bed: GardenBed) -> some View {
        let width = Metrics.bed.width * scale
        let unit = width / (GardenArtTable.shared?.unit.mound.width ?? width)
        let height = (GardenArtTable.shared?.unit.mound.height ?? 0) * unit
        let touch = max(RencanLayout.tapTarget, width * Metrics.bedTouchRatio)
        return Button(action: onBed) {
            Color.clear
                .frame(width: width, height: touch)
                .overlay(alignment: .bottom) {
                    if let table = GardenArtTable.shared?.unit {
                        GardenTopper(
                            art: setting.art, soil: bed.soil,
                            unit: scale * Metrics.bedLeafScale, table: table
                        )
                        .padding(.bottom, height / 2)
                    }
                }
                .overlay(alignment: .bottom) {
                    GardenImage(
                        art: setting.art, name: GardenArtName.mound(bed.soil),
                        size: CGSize(width: width, height: height)
                    )
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(GardenText.bedSpoken)
        .accessibilityIdentifier("garden-bed")
        .position(x: places.x(Metrics.bed.x), y: places.y(Metrics.bed.y) - touch / 2)
    }
}

// MARK: 背景與位置

/// 園子的背景，畫到滿版：照寬或照高放大到蓋滿，貼著螢幕下緣，左右裁一樣多。晚上壓暗、加月亮。
struct GardenBackdrop: View {
    private static let nightSaturation: Double = 0.7
    private static let nightHue: Double = 18

    let art: GardenArt
    let places: GardenPlaces
    let isNight: Bool

    var body: some View {
        ZStack {
            // 圖還沒讀到時先墊土色，畫面不會閃白
            Color.rencan.towerZone(0, "FloorBottom")
            GardenImage(art: art, name: GardenArtName.yard, size: places.sceneSize)
                .position(x: places.size.width / 2, y: places.y(GardenPlaces.design.height / 2))
                // 用乘的壓暗，天空還是藍的；蓋一層深色會變灰濁
                .colorMultiply(isNight ? Color.rencan.gardenNight : Color.rencan.onSeal)
                .saturation(isNight ? Self.nightSaturation : 1)
                .hueRotation(.degrees(isNight ? Self.nightHue : 0))
            if isNight {
                // 月亮貼著上緣，矮的螢幕才不會被裁掉
                GardenImage(art: art, name: GardenArtName.moon, size: places.sceneSize)
                    .position(x: places.size.width / 2, y: places.sceneSize.height / 2)
            }
        }
        .frame(width: places.size.width, height: places.size.height)
        .clipped()
        .accessibilityHidden(true)
    }
}

/// 稿子（390×844）上的位置換成螢幕上的位置。下緣對齊：按鈕也在下面，腳跟按鈕的距離才不會變。
struct GardenPlaces: Equatable {
    static let design = CGSize(width: 390, height: 844)

    let size: CGSize

    /// 稿子上的一點在螢幕上多大。
    var scale: CGFloat {
        max(size.width / Self.design.width, size.height / Self.design.height)
    }

    var sceneSize: CGSize {
        CGSize(width: Self.design.width * scale, height: Self.design.height * scale)
    }

    func x(_ value: CGFloat) -> CGFloat {
        size.width / 2 + (value - Self.design.width / 2) * scale
    }

    func y(_ value: CGFloat) -> CGFloat {
        size.height - (Self.design.height - value) * scale
    }
}
