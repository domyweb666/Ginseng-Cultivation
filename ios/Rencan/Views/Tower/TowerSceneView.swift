import RencanCore
import SwiftUI

/// 場景卡自己的版面常數。
private enum Metrics {
    /// 人蔘精立繪（4:5，跟圖一樣）、小怪、關主的大小
    static let portraitSize = CGSize(width: 96, height: 120)
    static let monsterSize: CGFloat = 96
    static let bossSize: CGFloat = 120
    /// 傷害數字每秒往上跳多高、跳多久
    static let damageLift: CGFloat = 6
    static let damageSeconds: Double = 0.4
    /// 血條跟著結算一秒走一次
    static let healthSeconds: Double = 1
    static let fullPercent: Double = 100
    /// 換來的擺設排成一列：十件都換齊，最窄的手機也排得下
    static let decorSize: CGFloat = 24
}

/// 爬塔主畫面的戰鬥場景（2026-12-20）：左邊人蔘精立繪，右邊眼前的妖怪，上面是牠的名字、在第幾層、
/// 怕哪一排，下面是血條，中間每秒跳一次傷害數字。數字都是 TowerReporter.scene 算好的，這裡只排版。
/// 深色卡用成就那一套的深棕底與奶油字。開了減少動態效果：數字不跳、血條直接換位置。這一頁不震動。
struct TowerSceneView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let scene: TowerScene
    /// 人蔘精現在的大境界；還沒有境界是 nil，用築基那張。
    let realmIndex: Int?
    /// 主畫面每結算一次加一，傷害數字跟著跳一下。
    let tick: Int
    /// 用靈石換來的擺設代號，照換的先後。
    let ownedDecor: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
            caption
            stage
            ProgressBar(
                percent: scene.healthFraction * Metrics.fullPercent,
                fillColor: Color.rencan.bright
            )
            .animation(
                reduceMotion ? nil : .linear(duration: Metrics.healthSeconds),
                value: scene.healthFraction
            )
            .accessibilityHidden(true)
            if !ownedDecor.isEmpty {
                decorShelf
            }
        }
        .padding(RencanLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.rencan.achievementBackground,
            in: RoundedRectangle(cornerRadius: RencanLayout.heroCornerRadius)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("tower-scene")
    }

    /// 妖怪的名字與牠在哪，下面一個小標籤寫怕哪一排（關主沒有）。
    private var caption: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(TowerText.target(scene))
                .font(RencanType.termBody)
                .foregroundStyle(Color.rencan.achievementCream)
            if let weakness = scene.weakness {
                RencanChip(text: TowerText.weakness(weakness))
            }
        }
    }

    private var stage: some View {
        HStack(alignment: .bottom, spacing: RencanLayout.groupSpacing) {
            portrait
            Spacer(minLength: 0)
            damage
            Spacer(minLength: 0)
            TowerArt(code: scene.targetCode, name: scene.targetName, size: targetSize)
        }
        .frame(maxWidth: .infinity)
    }

    /// 換來的擺設擺在場景最底下一列。名字洞府裡有寫，旁白不唸。
    private var decorShelf: some View {
        HStack(spacing: RencanLayout.barGap) {
            ForEach(TowerTables.decor.filter { ownedDecor.contains($0.code) }, id: \.code) { item in
                TowerArt(code: item.code, name: item.name, size: Metrics.decorSize)
            }
        }
    }

    private var targetSize: CGFloat {
        scene.phase == .boss ? Metrics.bossSize : Metrics.monsterSize
    }

    private var portrait: some View {
        Image(RencanPortrait.name(realmIndex: realmIndex))
            .resizable()
            .scaledToFill()
            .frame(width: Metrics.portraitSize.width, height: Metrics.portraitSize.height)
            .clipShape(RoundedRectangle(cornerRadius: RencanLayout.portraitCornerRadius))
            .accessibilityHidden(true)
    }

    /// 每秒打掉多少血。放在兩個角色中間，跟著結算一上一下跳。
    private var damage: some View {
        Text(TowerText.damage(scene.damagePerSecond))
            .font(RencanType.statNumber)
            .monospacedDigit()
            .foregroundStyle(Color.rencan.bright)
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .offset(y: damageOffset)
            .animation(
                reduceMotion ? nil : .easeOut(duration: Metrics.damageSeconds), value: tick
            )
            .padding(.bottom, Metrics.portraitSize.height / 2)
    }

    private var damageOffset: CGFloat {
        guard !reduceMotion else { return 0 }
        return tick.isMultiple(of: 2) ? 0 : -Metrics.damageLift
    }
}
