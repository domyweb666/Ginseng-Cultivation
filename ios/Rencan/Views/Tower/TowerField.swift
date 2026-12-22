import RencanCore
import SwiftUI

/// 戰場的版面常數，照介面稿（390×844）。
private enum Metrics {
    /// 妖怪寬度最多佔螢幕幾成
    static let monsterWidthRatio: CGFloat = 0.744
    static let minimumMonster: CGFloat = 96
    /// 人蔘精的腳比地板線低多少（妖怪大小的幾成）
    static let heroDropRatio: CGFloat = 0.255
    /// 妖怪跟上面那一塊至少離多遠
    static let topGap: CGFloat = 12
    static let bottomGap: CGFloat = 4
    /// 圖的下緣有透明邊，往下挪一點腳才踩在地上
    static let monsterSinkRatio: CGFloat = 0.05
    static let shadowWidthRatio: CGFloat = 0.62
    static let shadowHeightRatio: CGFloat = 0.09
    static let shadowOpacity: Double = 0.3
    /// 減少動態、低耗電時只有數字會換，一秒更新十次就夠
    static let calmInterval: Double = 0.1
}

/// 戰場上每樣東西的位置，從中間那塊空地（上面的資訊與下面的按鈕之間）算出來。
/// 螢幕矮、字放大時空地變小，妖怪跟著縮，不會跟按鈕疊在一起。
struct TowerPlaces: Equatable {
    let size: CGSize
    let monsterSize: CGFloat
    let floorY: CGFloat
    let heroFootY: CGFloat
    /// 空地的上緣
    let topY: CGFloat

    init(arena: CGRect, size: CGSize) {
        let room = arena.height - Metrics.topGap - Metrics.bottomGap
        let widest = size.width * Metrics.monsterWidthRatio
        let side = max(Metrics.minimumMonster, min(widest, room / (1 + Metrics.heroDropRatio)))
        self.size = size
        topY = arena.minY + Metrics.topGap
        monsterSize = side
        heroFootY = arena.maxY - Metrics.bottomGap
        floorY = heroFootY - side * Metrics.heroDropRatio
    }

    var monsterCenter: CGPoint {
        CGPoint(x: size.width / 2, y: floorY - monsterSize / 2)
    }
}

/// 會動的那一層：妖怪、人蔘精、特效。全部由這裡一個 TimelineView 給時間，上面的資訊與下面的按鈕
/// 不在裡面，不會每一格跟著重算。由下到上：妖怪、招式特效、人蔘精、數字與靈石。
/// 進背景、開洞府、自動測試就停住；減少動態、低耗電（isCalm）時東西都不動，只有數字照跳。
struct TowerField: View {
    let stage: TowerStage
    let places: TowerPlaces
    let isPlaying: Bool
    let isCalm: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: interval, paused: !isPlaying)) { timeline in
            let now = stage.frozenAt ?? timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                shadow
                monster(now)
                effects(now, layer: .skills)
                TowerHero(
                    clips: stage.show.clips, swing: stage.swing, now: now,
                    swungAt: stage.show.swungAt, monsterSize: places.monsterSize,
                    footY: places.heroFootY, isStill: !isShowing
                )
                effects(now, layer: .numbers)
            }
        }
        .frame(width: places.size.width, height: places.size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var interval: Double? { isCalm ? Metrics.calmInterval : nil }
    /// 有沒有放動作：會動的時候，或 UI 測試停在打中的那一刻。
    private var isShowing: Bool { (isPlaying && !isCalm) || stage.frozenAt != nil }

    private func effects(_ now: Double, layer: TowerEffectsCanvas.Layer) -> some View {
        TowerEffectsCanvas(
            effects: stage.show.effects, sheets: stage.show.skillSheets, places: places,
            now: now, layer: layer, isCalm: isCalm
        )
    }

    private var shadow: some View {
        Ellipse()
            .fill(Color.rencan.towerPlate.opacity(Metrics.shadowOpacity))
            .frame(
                width: places.monsterSize * Metrics.shadowWidthRatio,
                height: places.monsterSize * Metrics.shadowHeightRatio
            )
            .position(x: places.monsterCenter.x, y: places.floorY)
    }

    private func monster(_ now: Double) -> some View {
        let target = stage.shownTarget
        let pose = isShowing ? pose(now, isBoss: target.isBoss) : stillPose
        return TowerArt(code: target.code, name: target.name, size: places.monsterSize)
            .scaleEffect(x: pose.scaleX, y: pose.scaleY, anchor: .bottom)
            .rotationEffect(.degrees(pose.degrees), anchor: .bottom)
            .opacity(pose.opacity)
            .position(places.monsterCenter)
            .offset(
                x: pose.offsetX,
                y: pose.offsetY + places.monsterSize * Metrics.monsterSinkRatio
            )
    }

    private func pose(_ now: Double, isBoss: Bool) -> TowerPose {
        TowerMotion.pose(
            now, moments: stage.show.moments, isBoss: isBoss, side: places.monsterSize
        )
    }

    /// 停住的時候：打倒了就不見，其他照原樣站著。
    private var stillPose: TowerPose {
        TowerPose(opacity: stage.isMonsterDown ? 0 : 1)
    }
}
