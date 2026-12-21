import RencanCore
import SwiftUI

/// 特效的大小與走法，照介面稿。
private enum Metrics {
    static let numberSize: CGFloat = 26
    static let skillNumberSize: CGFloat = 40
    static let outlineWidth: CGFloat = 2
    static let outlineSteps = 8
    /// 數字：先彈大、停一下、往上飄走
    static let popShare: Double = 0.18
    static let fadeShare: Double = 0.7
    static let startScale: Double = 0.6
    static let popRise: CGFloat = 14
    static let holdRise: CGFloat = 40
    static let endRise: CGFloat = 62
    static let numberSpread: CGFloat = 0.5
    static let numberLift: CGFloat = 0.12
    static let skillLift: CGFloat = 0.36
    static let strokeWidth: CGFloat = 10
    /// 四招：在哪個時間點最大，形狀在自己框裡的大小
    static let skillPeak: Double = 0.4
    static let spikeBox = CGSize(width: 300, height: 70)
    static let palmBox = CGSize(width: 110, height: 120)
    static let waveBox = CGSize(width: 160, height: 160)
    static let starBox = CGSize(width: 60, height: 60)
    static let stoneBox = CGSize(width: 24, height: 24)
    /// 稿子上的妖怪大小，特效照現在的妖怪縮放
    static let designMonster: CGFloat = 290
    static let palmFrom = CGSize(width: -150, height: 70)
    static let palmScale: CGFloat = 1.3
    static let waveWidth: CGFloat = 11
    static let waveOutline: CGFloat = 20
    static let waveDegrees: Double = 70
    static let starGap: CGFloat = 70
    static let starDrop: CGFloat = 40
    static let starCount = 3
    static let stoneCount = 5
    static let bossStoneCount = 12
    static let stoneSpread: CGFloat = 250
    static let stoneRise: CGFloat = 100
    static let stoneSide: CGFloat = 16
    /// 靈石：落地、停一下、飛走的時間點
    static let stoneLand: Double = 0.42
    static let stoneLeave: Double = 0.55
    /// 飛到右上角靈石膠囊的位置（離右邊、離頂端）
    static let purseInset = CGSize(width: 70, height: 84)
}

/// 傷害數字、四招特效、飛走的靈石。畫在一張 Canvas 上，一次最多十幾個。
struct TowerEffectsCanvas: View {
    let effects: [TowerEffect]
    let sheets: [MoveGroup: TowerSheet]
    let places: TowerPlaces
    let now: Double
    let layer: Layer
    /// 減少動態：數字原地出現再淡掉，不彈不飄
    let isCalm: Bool

    /// 招式特效在人蔘精下面，數字與靈石在最上面，所以分兩張畫。
    enum Layer {
        case skills
        case numbers
    }

    var body: some View {
        Canvas { context, _ in
            for effect in effects where effect.isSkill == (layer == .skills) {
                let share = TowerMotion.progress(now, since: effect.start, seconds: effect.seconds)
                guard let share else { continue }
                draw(effect, share: share, in: context)
            }
        }
    }

    private var scale: CGFloat { places.monsterSize / Metrics.designMonster }

    private func draw(_ effect: TowerEffect, share: Double, in context: GraphicsContext) {
        switch effect.kind {
        case .number(let damage, let isSkill):
            drawNumber(damage, isSkill: isSkill, effect: effect, share: share, in: context)
        case .skill(let group):
            if let sheet = sheets[group] {
                draw(sheet, group: group, start: effect.start, in: context)
            } else {
                drawSkill(group, share: share, in: context)
            }
        case .stones(let isBoss):
            drawStones(effect, isBoss: isBoss, share: share, in: context)
        }
    }

    // MARK: 數字

    private func drawNumber(
        _ damage: Double, isSkill: Bool, effect: TowerEffect, share: Double,
        in context: GraphicsContext
    ) {
        var layer = context
        let spread = CGFloat(effect.spread() - 1 / 2) * places.monsterSize * Metrics.numberSpread
        let lift = places.monsterSize * (isSkill ? Metrics.skillLift : Metrics.numberLift)
        let center = places.monsterCenter
        layer.translateBy(x: center.x + spread, y: center.y - lift - (isCalm ? 0 : rise(share)))
        let zoom = !isCalm && share < Metrics.popShare ? pop(share / Metrics.popShare) : 1
        layer.scaleBy(x: zoom, y: zoom)
        layer.opacity = share < Metrics.fadeShare ? 1 : (1 - share) / (1 - Metrics.fadeShare)
        let size = isSkill ? Metrics.skillNumberSize : Metrics.numberSize
        let text = Text(TowerText.number(damage)).font(RencanType.towerDamage(size))
        let edge = layer.resolve(text.foregroundStyle(Color.rencan.towerOutline))
        for offset in outlineOffsets {
            layer.draw(edge, at: offset)
        }
        let ink = isSkill ? Color.rencan.towerCrit : Color.rencan.towerInk
        layer.draw(layer.resolve(text.foregroundStyle(ink)), at: .zero)
    }

    private func pop(_ part: Double) -> CGFloat {
        Metrics.startScale + (1 - Metrics.startScale) * part
    }

    private func rise(_ share: Double) -> CGFloat {
        if share < Metrics.popShare {
            return Metrics.popRise * share / Metrics.popShare
        }
        if share < Metrics.fadeShare {
            let part = (share - Metrics.popShare) / (Metrics.fadeShare - Metrics.popShare)
            return Metrics.popRise + (Metrics.holdRise - Metrics.popRise) * part
        }
        let part = (share - Metrics.fadeShare) / (1 - Metrics.fadeShare)
        return Metrics.holdRise + (Metrics.endRise - Metrics.holdRise) * part
    }

    /// 八個方向各描一次，當作描邊。
    private var outlineOffsets: [CGPoint] {
        (0..<Metrics.outlineSteps).map { step in
            let angle = 2 * Double.pi * Double(step) / Double(Metrics.outlineSteps)
            return CGPoint(
                x: Metrics.outlineWidth * cos(angle), y: Metrics.outlineWidth * sin(angle)
            )
        }
    }

    // MARK: 四招

    /// 有逐格圖的那一招：照資料表的節奏播。
    private func draw(
        _ sheet: TowerSheet, group: MoveGroup, start: Double, in context: GraphicsContext
    ) {
        guard let index = TowerSkillArt.timing.frame(at: now - start) else { return }
        let area = TowerSkillArt.entry(group).frame(in: places)
        context.draw(Image(uiImage: sheet.frames[index]), in: area)
    }

    /// 還沒有圖的那一招先用程式畫的形狀頂著，四招的圖都放進來之後整段拿掉。
    private func drawSkill(_ group: MoveGroup, share: Double, in context: GraphicsContext) {
        let peak = Metrics.skillPeak
        let entry = min(1, share / peak)
        let exit = share < peak ? 0 : (share - peak) / (1 - peak)
        var layer = context
        layer.opacity = 1 - exit
        let color = Color.rencan.towerEffect(group)
        let center = places.monsterCenter
        switch group {
        case .legs:
            layer.translateBy(x: center.x, y: places.floorY)
            layer.scaleBy(x: scale, y: scale * entry)
            stamp("spike", box: Metrics.spikeBox, anchorY: 1, color: color, in: layer)
        case .push:
            let left = 1 - entry
            layer.translateBy(
                x: center.x + Metrics.palmFrom.width * scale * left,
                y: center.y + Metrics.palmFrom.height * scale * left
            )
            let zoom = scale * (Metrics.palmScale * entry + left / 2)
            layer.scaleBy(x: zoom, y: zoom)
            stamp("palm", box: Metrics.palmBox, color: color, in: layer)
        case .pull:
            layer.translateBy(x: center.x, y: center.y)
            layer.rotate(by: .degrees(Metrics.waveDegrees * (1 - entry - exit)))
            layer.scaleBy(x: scale, y: scale)
            wave(color: color, in: layer)
        case .home:
            for index in 0..<Metrics.starCount {
                var star = layer
                let side = CGFloat(index - 1) * Metrics.starGap * scale
                let drop = index == 1 ? Metrics.starDrop * scale : 0
                star.translateBy(x: center.x + side, y: center.y - drop)
                star.scaleBy(x: scale * entry, y: scale * entry)
                stamp("star", box: Metrics.starBox, color: color, in: star)
            }
        }
    }

    private func shape(_ name: String) -> Path {
        TowerScenery.effectPaths[name] ?? Path()
    }

    /// 把一個形狀蓋上去：先描深色邊再填色。anchorY 是形狀的哪個高度對到現在的原點（1 是底部）。
    private func stamp(
        _ name: String, box: CGSize, anchorY: CGFloat = 0.5, color: Color,
        in context: GraphicsContext
    ) {
        var layer = context
        layer.translateBy(x: -box.width / 2, y: -box.height * anchorY)
        let path = shape(name)
        let style = StrokeStyle(lineWidth: Metrics.strokeWidth, lineJoin: .round)
        layer.stroke(path, with: .color(Color.rencan.towerOutline), style: style)
        layer.fill(path, with: .color(color))
    }

    private func wave(color: Color, in context: GraphicsContext) {
        var layer = context
        layer.translateBy(x: -Metrics.waveBox.width / 2, y: -Metrics.waveBox.height / 2)
        let path = shape("wave")
        let edge = StrokeStyle(lineWidth: Metrics.waveOutline, lineCap: .round)
        let body = StrokeStyle(lineWidth: Metrics.waveWidth, lineCap: .round)
        layer.stroke(path, with: .color(Color.rencan.towerOutline), style: edge)
        layer.stroke(path, with: .color(color), style: body)
    }

    // MARK: 靈石

    private func drawStones(
        _ effect: TowerEffect, isBoss: Bool, share: Double, in context: GraphicsContext
    ) {
        let count = isBoss ? Metrics.bossStoneCount : Metrics.stoneCount
        let start = CGPoint(x: places.monsterCenter.x, y: places.floorY)
        for index in 0..<count {
            let side = CGFloat(effect.spread(index) - 1 / 2) * Metrics.stoneSpread * scale
            let height = Metrics.stoneRise * scale * CGFloat(1 / 2 + effect.spread(index + 1) / 2)
            var layer = context
            let spot = stoneSpot(share, start: start, side: side, height: height)
            layer.translateBy(x: spot.x, y: spot.y)
            let zoom = Metrics.stoneSide / Metrics.stoneBox.width
            layer.scaleBy(x: zoom, y: zoom)
            stamp("stone", box: Metrics.stoneBox, color: Color.rencan.towerStoneLight, in: layer)
        }
    }

    /// 拋起來、落地、停一下，再飛到右上角。
    private func stoneSpot(
        _ share: Double, start: CGPoint, side: CGFloat, height: CGFloat
    ) -> CGPoint {
        let ground = CGPoint(x: start.x + side, y: start.y)
        if share < Metrics.stoneLand {
            let part = share / Metrics.stoneLand
            let arc = 4 * part * (1 - part)
            return CGPoint(x: start.x + side * part, y: start.y - height * arc)
        }
        guard share > Metrics.stoneLeave else { return ground }
        let part = (share - Metrics.stoneLeave) / (1 - Metrics.stoneLeave)
        let eased = part * part
        let purse = CGPoint(
            x: places.size.width - Metrics.purseInset.width, y: Metrics.purseInset.height
        )
        return CGPoint(
            x: ground.x + (purse.x - ground.x) * eased,
            y: ground.y + (purse.y - ground.y) * eased
        )
    }
}
