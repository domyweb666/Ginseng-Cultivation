import RencanCore
import SwiftUI

/// 晚上那一頁與換土表單的版面常數。位置是稿子（390×844）上的點。
private enum Metrics {
    /// 鑽進土裡的人蔘精
    static let diverSize = CGSize(width: 150, height: 200)
    static let diverMiddle: CGFloat = 510
    static let diverAnchor = UnitPoint(x: 0.5, y: 0.3)
    static let leafDelay: Double = 0.12
    /// 睡著的 Z
    static let snoreX: CGFloat = 246
    static let snoreY: CGFloat = 419
    static let snoreSize: CGFloat = 30
    static let snoreSeconds: Double = 3
    static let snoreCount = 3
    static let snoreDrift: Double = 46
    static let snoreStart: Double = 20
    static let snoreRise: Double = 106
    static let snoreSmall: Double = 0.5
    static let snoreGrow: Double = 0.7
    static let snoreShown: Double = 0.25
    /// 不動的時候停在這一刻，三個 Z 都看得到
    static let snoreStill: Double = 0.9
    /// 月亮在 moon.webp 裡從哪到哪（量素材：月牙 130 到 208，星星散在 117 到 283）、離別的東西至少多遠
    static let moonTop: CGFloat = 130
    static let moonBottom: CGFloat = 208
    static let moonGap: CGFloat = 8
    static let frameSeconds: Double = 1.0 / 30
    /// 換土那一列：小人蔘的圖多寬、選中的框
    static let sampleWidth: CGFloat = 64
    static let samplePixels = 240
    static let sampleFace = 1
    static let pickedLine: CGFloat = 2
}

// MARK: 晚上

/// 晚上：從戰場過來先看牠鑽進土裡，之後就是睡著的土堆。沒有快轉，換土或回園子。
struct GardenNight: View {
    @Environment(TowerCenter.self) private var towers
    let setting: GardenSetting
    let bed: GardenBed
    let today: String
    let dives: Bool
    /// 還有前幾天的可以拔
    let hasRipe: Bool
    let onSoil: () -> Void
    let onLeave: () -> Void
    @State private var jolt = GardenJolt()
    @State private var appearedAt = Date()
    @State private var hasLanded = false
    @State private var leafAt: Date?

    var body: some View {
        ZStack {
            GardenBackdrop(art: setting.art, places: setting.places, isNight: true)
            if isDiving {
                diver
            } else {
                GardenLeaf(setting: setting, soil: bed.soil, moveAt: leafAt, move: .leafUp)
            }
            GardenMound(setting: setting, soil: bed.soil, squashedAt: jolt.squashedAt)
            GardenDirtLayer(setting: setting, soil: bed.soil, jolt: jolt)
            if !isDiving {
                GardenSnore(setting: setting)
            }
            chrome
        }
        .task {
            jolt.isStill = setting.isCalm
            guard isDiving, await Task.pause(seconds: GardenMove.dive.seconds) else { return }
            land()
        }
    }

    private var isDiving: Bool { dives && !setting.isCalm && !hasLanded }

    private func land() {
        hasLanded = true
        leafAt = Date(timeIntervalSinceNow: Metrics.leafDelay)
        jolt.squash()
        jolt.throwDirt(.dive)
        HapticsService.light()
    }

    private var diver: some View {
        let scale = setting.places.scale
        return Image(GardenArtName.hero)
            .resizable()
            .scaledToFit()
            .frame(width: Metrics.diverSize.width * scale, height: Metrics.diverSize.height * scale)
            .modifier(
                GardenMoving(
                    move: .dive, startedAt: appearedAt, scale: scale, anchor: Metrics.diverAnchor
                )
            )
            .position(
                x: setting.places.x(GardenGround.center), y: setting.places.y(Metrics.diverMiddle)
            )
            .accessibilityHidden(true)
    }

    private var chrome: some View {
        GardenChrome(
            setting: setting, title: GardenText.sleepingIn(soil),
            tip: GardenText.waiting(bed, today: today)
        ) {
            HStack(spacing: RencanLayout.groupSpacing) {
                // 只有一種土就沒得換
                if GardenEngine.soilCount(towers.progress) > 1 {
                    Button(GardenText.changeSoil, action: onSoil)
                        .buttonStyle(GardenButtonStyle(isPrimary: false))
                        .accessibilityIdentifier("garden-soil")
                }
                Button(hasRipe ? GardenText.goPull : GardenText.backToYard, action: onLeave)
                    .buttonStyle(GardenButtonStyle())
                    .accessibilityIdentifier("garden-leave")
            }
        }
    }

    private var soil: GardenSoil {
        let soils = GardenTables.soils
        return soils[max(0, min(soils.count - 1, bed.soil))]
    }
}

/// 睡著的三個 Z，一個接一個往右上飄。
private struct GardenSnore: View {
    let setting: GardenSetting

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: Metrics.frameSeconds,
                paused: setting.isCalm || !setting.isPlaying
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let shown = setting.isCalm ? Metrics.snoreStill : time
            ZStack {
                ForEach(0..<Metrics.snoreCount, id: \.self) { index in
                    letter(share(index, at: shown))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 這一個飄到幾成。
    private func share(_ index: Int, at time: Double) -> Double {
        let turns = time / Metrics.snoreSeconds + Double(index) / Double(Metrics.snoreCount)
        return turns.truncatingRemainder(dividingBy: 1)
    }

    private func letter(_ share: Double) -> some View {
        let places = setting.places
        let fade = (1 - share) / (1 - Metrics.snoreShown)
        let drift = Metrics.snoreDrift * share
        let rise = Metrics.snoreStart - Metrics.snoreRise * share
        return Text(verbatim: "Z")
            .font(RencanType.towerDamage(Metrics.snoreSize))
            .foregroundStyle(Color.rencan.towerInk)
            .scaleEffect(Metrics.snoreSmall + Metrics.snoreGrow * share)
            .opacity(min(share / Metrics.snoreShown, fade))
            .position(
                x: places.x(Metrics.snoreX + CGFloat(drift)),
                y: places.y(Metrics.snoreY + CGFloat(rise))
            )
    }
}

/// 月亮與星星（moon.webp 跟背景同一張稿子那麼大，月牙在右上）。平常貼著螢幕上緣畫，天空被裁掉的
/// 螢幕上才不會跟著被裁掉。分頁列把場景往上抬之後，矮的螢幕（375×667）貼著上緣會壓到籬笆與睡覺的 Z，
/// 這時整張往上移到月牙在 Z 飄到最高的地方上面，最多移到月牙快碰到螢幕上緣；標題膠囊在左邊，碰不到。
struct GardenMoon: View {
    let art: GardenArt
    let places: GardenPlaces

    var body: some View {
        GardenImage(art: art, name: GardenArtName.moon, size: places.sceneSize)
            .position(x: places.size.width / 2, y: places.sceneSize.height / 2 - raise)
    }

    /// 往上移多少。夠高的螢幕是 0，樣子跟以前一樣。
    private var raise: CGFloat {
        let snoreTop = places.y(Metrics.snoreY + CGFloat(Metrics.snoreStart - Metrics.snoreRise))
        let over = Metrics.moonBottom * places.scale + Metrics.moonGap - snoreTop
        let room = Metrics.moonTop * places.scale - Metrics.moonGap
        return max(0, min(over, room))
    }
}

/// 晚上才用到的兩個動作，數字照網頁稿。
extension GardenMove {
    /// 人蔘精跑進來，翻個身鑽進土裡
    static let dive = GardenMove(
        seconds: 1.5, marks: [diveStart, diveHop, diveStep, diveTurn, diveHead, diveIn, diveEnd]
    )
    private static let diveStart = Mark(share: 0, pose: TowerPose(offsetX: -260))
    private static let diveHop = Mark(
        share: 0.16, pose: TowerPose(offsetX: -150, offsetY: -30, degrees: 8)
    )
    private static let diveStep = Mark(share: 0.32, pose: TowerPose(offsetX: -90))
    private static let diveTurn = Mark(
        share: 0.55, pose: TowerPose(offsetX: -30, offsetY: -190, degrees: 120)
    )
    private static let diveHead = Mark(share: 0.68, pose: TowerPose(offsetY: -120, degrees: 180))
    private static let diveIn = Mark(
        share: 0.9, pose: TowerPose(scaleX: 0.6, scaleY: 0.6, offsetY: 60, degrees: 180)
    )
    private static let diveEnd = Mark(
        share: 1, pose: TowerPose(scaleX: 0.1, scaleY: 0.1, offsetY: 90, degrees: 180, opacity: 0)
    )

    /// 鑽進去之後葉子冒出來。高度不能是 0，畫不出來
    static let leafUp = GardenMove(seconds: 0.42, marks: [leafSeed, leafTall, rest])
    private static let leafSeed = Mark(share: 0, pose: TowerPose(scaleX: 0.2, scaleY: 0.01))
    private static let leafTall = Mark(share: 0.6, pose: TowerPose(scaleX: 1.1, scaleY: 1.25))
}

// MARK: 換土

/// 換一塊土睡。只列拿到的，點了就換、表單收掉；不換也會長，一開始就幫他挑好了。
struct GardenSoilView: View {
    @Environment(TowerCenter.self) private var towers
    @Environment(\.dismiss) private var dismiss
    let bed: GardenBed
    let onPick: (Int) -> Void
    @State private var art = GardenArt(maximumPixels: Metrics.samplePixels)

    var body: some View {
        VStack(spacing: 0) {
            GardenPanelHeader(title: GardenText.soilTitle)
            ScrollView {
                VStack(spacing: RencanLayout.groupSpacing) {
                    ForEach(options, id: \.soil.index) { option in
                        row(option)
                    }
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
        }
        .foregroundStyle(Color.rencan.textPrimary)
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .task { await art.load(options.flatMap { GardenArtName.parts(of: sample($0)) }) }
        .onDisappear { art.release() }
    }

    private var options: [GardenSoilOption] {
        GardenEngine.soilOptions(towers.progress, group: bed.group)
    }

    /// 這種土會長出什麼樣子，拿那一排的第一種當例子。
    private func sample(_ option: GardenSoilOption) -> GardenSprout {
        GardenSprout(
            day: bed.day, group: bed.group, slot: 0, soil: option.soil.index,
            face: Metrics.sampleFace
        )
    }

    private func row(_ option: GardenSoilOption) -> some View {
        let isPicked = option.soil.index == bed.soil
        let shape = RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        return Button {
            onPick(option.soil.index)
            dismiss()
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                GardenCreature(art: art, sprout: sample(option), width: Metrics.sampleWidth)
                VStack(alignment: .leading, spacing: RencanLayout.chipVerticalPadding) {
                    Text(option.soil.name)
                        .font(RencanType.headline)
                    Text(GardenText.soilNote(option, group: bed.group))
                        .font(RencanType.subheadline)
                        .foregroundStyle(Color.rencan.textSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(RencanLayout.groupSpacing)
            .background(Color.rencan.surface, in: shape)
            .overlay(
                shape.strokeBorder(
                    isPicked ? Color.rencan.accent : Color.clear, lineWidth: Metrics.pickedLine
                )
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier("garden-soil-" + String(option.soil.index))
    }
}
