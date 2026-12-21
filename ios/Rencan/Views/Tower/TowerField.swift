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
    /// 關主從多高掉下來（妖怪大小的倍數）
    static let dropRatio: CGFloat = 1.6
}

/// 戰場上每樣東西的位置，從中間那塊空地（上面的資訊與下面的按鈕之間）算出來。
/// 螢幕矮、字放大、升招式清單打開時空地變小，妖怪跟著縮，不會跟按鈕疊在一起。
struct TowerPlaces: Equatable {
    let size: CGSize
    let monsterSize: CGFloat
    let floorY: CGFloat
    let heroFootY: CGFloat

    init(arena: CGRect, size: CGSize) {
        let room = arena.height - Metrics.topGap - Metrics.bottomGap
        let widest = size.width * Metrics.monsterWidthRatio
        let side = max(Metrics.minimumMonster, min(widest, room / (1 + Metrics.heroDropRatio)))
        self.size = size
        monsterSize = side
        heroFootY = arena.maxY - Metrics.bottomGap
        floorY = heroFootY - side * Metrics.heroDropRatio
    }

    var monsterCenter: CGPoint {
        CGPoint(x: size.width / 2, y: floorY - monsterSize / 2)
    }
}

/// 會動的那一層：妖怪、人蔘精、特效。全部由這裡一個 TimelineView 給時間，上面的資訊與下面的按鈕
/// 不在裡面，不會每一格跟著重算。isPlaying 是 false（減少動態、低耗電、進背景、自動測試）就停住。
struct TowerField: View {
    let stage: TowerStage
    let places: TowerPlaces
    let isPlaying: Bool

    var body: some View {
        TimelineView(.animation(paused: !isPlaying)) { timeline in
            let now = stage.frozenAt ?? timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                shadow
                monster(now)
                TowerHero(
                    clips: stage.clips, swing: stage.swing, now: now, swungAt: stage.swungAt,
                    monsterSize: places.monsterSize, footY: places.heroFootY,
                    isStill: !isShowing
                )
                if isShowing {
                    TowerEffectsCanvas(
                        effects: stage.effects, sheets: stage.skillSheets, places: places, now: now
                    )
                }
            }
        }
        .frame(width: places.size.width, height: places.size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 有沒有放特效與動作：會動的時候，或 UI 測試停在打中的那一刻。
    private var isShowing: Bool { isPlaying || stage.frozenAt != nil }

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
        let target = stage.battle.target
        let pose = isShowing ? pose(now, isBoss: target.isBoss) : stillPose
        return TowerArt(code: target.code, name: target.name, size: places.monsterSize)
            .scaleEffect(x: pose.scaleX, y: pose.scaleY, anchor: .bottom)
            .rotationEffect(.degrees(pose.degrees), anchor: .bottom)
            .opacity(pose.opacity)
            .position(places.monsterCenter)
            .offset(y: pose.offsetY + places.monsterSize * Metrics.monsterSinkRatio)
    }

    private func pose(_ now: Double, isBoss: Bool) -> TowerPose {
        TowerMotion.pose(
            now, moments: stage.moments, isBoss: isBoss,
            dropHeight: places.monsterSize * Metrics.dropRatio
        )
    }

    /// 停住的時候：打倒了就不見，其他照原樣站著。
    private var stillPose: TowerPose {
        TowerPose(opacity: stage.battle.health > 0 ? 1 : 0)
    }
}
