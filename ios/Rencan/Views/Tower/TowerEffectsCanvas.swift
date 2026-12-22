import RencanCore
import SwiftUI

/// 特效的大小與走法，照介面稿。
private enum Metrics {
    static let numberSize: CGFloat = 26
    /// 「−1 格」、打中弱點的「−2 格」與上面的「弱點！」
    static let cellsSize: CGFloat = 42
    static let weakCellsSize: CGFloat = 52
    static let weakWordRise: CGFloat = 52
    /// 直排的招式名：字多大、一個字佔多高、離螢幕右邊多遠
    static let calloutSize: CGFloat = 52
    static let calloutStep: CGFloat = 54
    static let calloutTrailing: CGFloat = 18
    /// 招式名：從多大縮到位、縮到位與開始淡掉的時間點
    static let calloutScale: Double = 1.7
    static let calloutArrive: Double = 0.16
    static let calloutFade: Double = 0.7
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
    static let stoneBox = CGSize(width: 24, height: 24)
    /// 稿子上的妖怪大小，特效照現在的妖怪縮放
    static let designMonster: CGFloat = 290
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

/// 傷害數字、大招特效與招式名、飛走的靈石。畫在一張 Canvas 上，一次最多十幾個。
struct TowerEffectsCanvas: View {
    let effects: [TowerEffect]
    let sheets: [MoveKey: TowerSheet]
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
        case .number(let damage):
            drawNumber(damage, effect: effect, share: share, in: context)
        case .cells(let cells, let isWeakness):
            drawCells(cells, isWeakness: isWeakness, effect: effect, share: share, in: context)
        case .callout(let name):
            drawCallout(name, share: share, in: context)
        case .skill(let key):
            drawSkill(key, start: effect.start, in: context)
        case .stones(let isBoss):
            drawStones(effect, isBoss: isBoss, share: share, in: context)
        }
    }

    // MARK: 數字

    private func drawNumber(
        _ damage: Double, effect: TowerEffect, share: Double, in context: GraphicsContext
    ) {
        let layer = floating(effect, lift: Metrics.numberLift, share: share, in: context)
        let font = RencanType.towerDamage(Metrics.numberSize)
        stamp(TowerText.number(damage), font: font, ink: Color.rencan.towerInk, in: layer)
    }

    /// 「−1 格」；打中弱點是金色的「−2 格」，上面多一行「弱點！」。
    private func drawCells(
        _ cells: Int, isWeakness: Bool, effect: TowerEffect, share: Double,
        in context: GraphicsContext
    ) {
        var layer = floating(effect, lift: Metrics.skillLift, share: share, in: context)
        let size = isWeakness ? Metrics.weakCellsSize : Metrics.cellsSize
        let ink = isWeakness ? Color.rencan.towerCrit : Color.rencan.towerInk
        let font = RencanType.towerDamage(size)
        stamp(TowerText.lostCells(cells), font: font, ink: ink, in: layer)
        guard isWeakness else { return }
        layer.translateBy(x: 0, y: -Metrics.weakWordRise)
        let wordFont = RencanType.towerDamage(Metrics.cellsSize)
        stamp(TowerText.weakHit, font: wordFont, ink: Color.rencan.towerInk, in: layer)
    }

    /// 會彈一下、往上飄走的那種字，擺好位置、大小、深淺。
    private func floating(
        _ effect: TowerEffect, lift: CGFloat, share: Double, in context: GraphicsContext
    ) -> GraphicsContext {
        var layer = context
        let spread = CGFloat(effect.spread() - 1 / 2) * places.monsterSize * Metrics.numberSpread
        let center = places.monsterCenter
        let height = center.y - places.monsterSize * lift - (isCalm ? 0 : rise(share))
        layer.translateBy(x: center.x + spread, y: height)
        let zoom = !isCalm && share < Metrics.popShare ? pop(share / Metrics.popShare) : 1
        layer.scaleBy(x: zoom, y: zoom)
        layer.opacity = share < Metrics.fadeShare ? 1 : (1 - share) / (1 - Metrics.fadeShare)
        return layer
    }

    /// 直排的招式名，在右上角，一個字一個字往下排。
    private func drawCallout(_ name: String, share: Double, in context: GraphicsContext) {
        let letters = Array(name)
        let height = CGFloat(letters.count) * Metrics.calloutStep
        var layer = context
        // 最下面一個字不低過妖怪的中間，也不頂出空地的上緣
        let middle = max(places.topY + height / 2, places.monsterCenter.y - height / 2)
        let trailing = Metrics.calloutTrailing + Metrics.calloutSize / 2
        layer.translateBy(x: places.size.width - trailing, y: middle)
        let part = min(1, share / Metrics.calloutArrive)
        let zoom = isCalm ? 1 : Metrics.calloutScale + (1 - Metrics.calloutScale) * part
        layer.scaleBy(x: zoom, y: zoom)
        let fade = (1 - share) / (1 - Metrics.calloutFade)
        layer.opacity = min(part, share < Metrics.calloutFade ? 1 : fade)
        layer.translateBy(x: 0, y: (Metrics.calloutStep - height) / 2)
        let font = RencanType.towerGlyph(Metrics.calloutSize)
        for letter in letters {
            stamp(String(letter), font: font, ink: Color.rencan.towerInk, in: layer)
            layer.translateBy(x: 0, y: Metrics.calloutStep)
        }
    }

    /// 描邊的字，中心在原點。
    private func stamp(_ words: String, font: Font, ink: Color, in context: GraphicsContext) {
        let text = Text(words).font(font)
        let edge = context.resolve(text.foregroundStyle(Color.rencan.towerOutline))
        for offset in outlineOffsets {
            context.draw(edge, at: offset)
        }
        context.draw(context.resolve(text.foregroundStyle(ink)), at: .zero)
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

    // MARK: 招式

    /// 招式特效：哪一招用哪張圖、多大、放哪裡都查 TowerSkillArt。
    private func drawSkill(_ key: MoveKey, start: Double, in context: GraphicsContext) {
        guard let art = TowerSkillArt.entry(key), let sheet = sheets[key],
            let index = TowerSkillArt.timing.frame(at: now - start)
        else { return }
        context.draw(Image(uiImage: sheet.frames[index]), in: art.frame(in: places))
    }

    // MARK: 靈石

    private static let stoneShape = Path { path in
        let box = Metrics.stoneBox
        path.move(to: CGPoint(x: 0, y: -box.height / 2))
        path.addLine(to: CGPoint(x: box.width / 2, y: 0))
        path.addLine(to: CGPoint(x: 0, y: box.height / 2))
        path.addLine(to: CGPoint(x: -box.width / 2, y: 0))
        path.closeSubpath()
    }

    /// 一顆靈石：先描深色邊再填色。
    private func stampStone(in context: GraphicsContext) {
        let style = StrokeStyle(lineWidth: Metrics.strokeWidth, lineJoin: .round)
        let shape = Self.stoneShape
        context.stroke(shape, with: .color(Color.rencan.towerOutline), style: style)
        context.fill(shape, with: .color(Color.rencan.towerStoneLight))
    }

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
            stampStone(in: layer)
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
