import CoreGraphics
import Foundation
import ImageIO
import Observation
import RencanCore
import SwiftUI
import UIKit

/// garden.json：臉、頭頂要貼在身體的哪裡（.vibe/tools/garden_art.mjs 產的）。
/// 單位是稿子上的點，身體的畫布寬 240、高 280。
struct GardenArtTable: Decodable {
    struct Unit: Decodable {
        let faceSize: CGSize
        let topperSize: CGSize
        /// 頭頂的根部離圖的下緣多高
        let topperRoot: CGFloat
        let mound: CGSize
    }

    struct Kind: Decodable {
        let face: CGPoint
        let faceTurned: Bool
        let top: CGPoint
        let topRotation: Double
        let topScale: CGFloat
        /// 拔到一半時，身體頂端離畫布上緣多遠
        let pullTop: CGFloat
    }

    static let canvas = CGSize(width: 240, height: 280)

    let unit: Unit
    let kinds: [String: Kind]

    /// 只讀一次。讀不到是 nil，小人蔘就不畫，不擋畫面；UI 測試的截圖看得出來。
    static let shared: GardenArtTable? = {
        guard let url = Bundle.main.url(forResource: "garden", withExtension: "json") else {
            return nil
        }
        do {
            return try JSONDecoder().decode(GardenArtTable.self, from: Data(contentsOf: url))
        } catch {
            return nil
        }
    }()

    static func kind(of sprout: GardenSprout) -> Kind? {
        guard let code = GardenArtName.kindCode(sprout) else { return nil }
        return shared?.kinds[code]
    }
}

/// Resources/Garden 裡的檔名。
enum GardenArtName {
    static let yard = "yard"
    static let moon = "moon"
    /// 人蔘精正面站著的那張，在 Assets 裡
    static let hero = "tower-hero"
    private static let gold = "gold"

    /// 小怪的圖也在 Assets 裡（tower-m11）。
    static func monster(_ code: String) -> String { "tower-" + code }

    /// 小怪的圖下面空幾成。多半一樣，矮胖的那幾隻空得多，不補會浮在影子上面。
    static func monsterGap(_ code: String) -> CGFloat { wideGaps[code] ?? usualGap }
    private static let usualGap: CGFloat = 0.098
    private static let wideGaps: [String: CGFloat] = [
        "m11": 0.162, "m13": 0.152, "m22": 0.188, "m33": 0.156, "m51": 0.125, "m52": 0.125,
    ]

    static func mound(_ soil: Int) -> String { "mound-" + String(soil) }
    static func top(_ soil: Int) -> String { "top-" + String(soil) }
    static func face(_ index: Int) -> String { "face-" + String(index) }

    static func body(_ sprout: GardenSprout) -> String? {
        kindCode(sprout).map { code in
            "body-" + code + "-" + (sprout.isGold ? gold : String(sprout.soil))
        }
    }

    static func kindCode(_ sprout: GardenSprout) -> String? {
        GardenTables.kinds.first { $0.group == sprout.group && $0.slot == sprout.slot }?.code
    }

    /// 畫這一隻要哪幾張。偷睡的小怪用 Assets 的圖，不用另外讀。
    static func parts(of sprout: GardenSprout) -> [String] {
        guard sprout.monster == nil, let body = body(sprout) else { return [] }
        return [body, face(sprout.face), top(sprout.soil)]
    }
}

/// 園子要用的圖。一頁一份，離開那一頁就整份放掉。
@MainActor
@Observable
final class GardenArt {
    private(set) var images: [String: UIImage] = [:]
    /// 圖最長的那一邊最多讀幾像素；nil 是照原檔。圖鑑一格很小，讀小張的就好。
    private let maximumPixels: Int?

    init(maximumPixels: Int? = nil) {
        self.maximumPixels = maximumPixels
    }

    /// 讀過的不重讀，讀不到的不放進來。讀到一半離開就停。
    func load(_ names: [String]) async {
        for name in names where images[name] == nil {
            let image = await GardenArtFile.load(name, maximumPixels: maximumPixels)
            guard !Task.isCancelled else { return }
            images[name] = image
        }
    }

    func release() {
        images = [:]
    }
}

private enum GardenArtFile {
    static let fileExtension = "webp"

    /// 讀檔、解開。不掛在主執行緒上，解一張大圖不會卡住畫面。
    static func load(_ name: String, maximumPixels: Int?) async -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: fileExtension),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        else { return nil }
        guard let maximumPixels else {
            let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
            return CGImageSourceCreateImageAtIndex(source, 0, options).map { UIImage(cgImage: $0) }
        }
        var options: [CFString: Any] = [kCGImageSourceShouldCacheImmediately: true]
        options[kCGImageSourceCreateThumbnailFromImageAlways] = true
        options[kCGImageSourceThumbnailMaxPixelSize] = maximumPixels
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            .map { UIImage(cgImage: $0) }
    }
}

/// 一張讀進來的圖，還沒讀到或讀不到就空著。
struct GardenImage: View {
    let art: GardenArt
    let name: String
    let size: CGSize

    var body: some View {
        Group {
            if let image = art.images[name] {
                Image(uiImage: image)
                    .resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }
}

/// 一隻小人蔘：身體、頭頂、臉三張疊起來；偷睡的小怪是一整張。腳底在外框的下緣。
/// 名字由外面的字或旁白標籤寫，這裡不唸。
struct GardenCreature: View {
    let art: GardenArt
    let sprout: GardenSprout
    let width: CGFloat
    /// 拔到一半時頭頂另外畫在手抓的地方，這裡就不畫
    var hasTop = true

    var body: some View {
        Group {
            if let monster = sprout.monster {
                Image(GardenArtName.monster(monster))
                    .resizable()
                    .scaledToFit()
                    .frame(width: size.width, height: size.height, alignment: edge)
                    .offset(y: hasTop ? width * GardenArtName.monsterGap(monster) : 0)
            } else {
                pieces
            }
        }
        .accessibilityHidden(true)
    }

    private var unit: CGFloat { width / GardenArtTable.canvas.width }
    private var size: CGSize { CGSize(width: width, height: GardenArtTable.canvas.height * unit) }
    /// 拔到一半的從頭頂對齊，站著的從腳底對齊
    private var edge: Alignment { hasTop ? .bottom : .top }

    private var pieces: some View {
        Color.clear
            .frame(width: size.width, height: size.height)
            .overlay {
                if let name = GardenArtName.body(sprout) {
                    GardenImage(art: art, name: name, size: size)
                }
            }
            .overlay {
                if let table = GardenArtTable.shared, let kind = GardenArtTable.kind(of: sprout) {
                    if hasTop {
                        top(kind, table.unit)
                    }
                    face(kind, table.unit)
                }
            }
    }

    private func face(_ kind: GardenArtTable.Kind, _ table: GardenArtTable.Unit) -> some View {
        GardenImage(
            art: art, name: GardenArtName.face(sprout.face),
            size: CGSize(width: table.faceSize.width * unit, height: table.faceSize.height * unit)
        )
        .rotationEffect(.degrees(kind.faceTurned ? 180 : 0))
        .position(x: kind.face.x * unit, y: kind.face.y * unit)
    }

    private func top(_ kind: GardenArtTable.Kind, _ table: GardenArtTable.Unit) -> some View {
        GardenTopper(art: art, soil: sprout.soil, unit: unit * kind.topScale, table: table)
            .rotationEffect(.degrees(kind.topRotation), anchor: GardenTopper.root(table))
            .position(
                x: kind.top.x * unit,
                y: kind.top.y * unit + GardenTopper.rise(table) * unit * kind.topScale
            )
    }
}

/// 頭頂：葉子加上那種土的東西。
struct GardenTopper: View {
    let art: GardenArt
    let soil: Int
    /// 稿子上的一點在螢幕上多大
    let unit: CGFloat
    let table: GardenArtTable.Unit

    var body: some View {
        GardenImage(
            art: art, name: GardenArtName.top(soil),
            size: CGSize(
                width: table.topperSize.width * unit, height: table.topperSize.height * unit
            )
        )
    }

    /// 根部在圖裡的位置，轉、拉長都以這裡為準。
    static func root(_ table: GardenArtTable.Unit) -> UnitPoint {
        UnitPoint(x: 0.5, y: 1 - table.topperRoot / table.topperSize.height)
    }

    /// 根部對到某一點時，圖的正中間要在那一點的下面多遠（負的是上面）。
    static func rise(_ table: GardenArtTable.Unit) -> CGFloat {
        table.topperRoot - table.topperSize.height / 2
    }
}

// MARK: 土堆、葉子、土塊

/// 土堆那一塊的位置與大小，晚上跟早上同一個地方。都是稿子（390×844）上的點。
enum GardenGround {
    static let center: CGFloat = 195
    /// 土面：身體露出這條線才看得到
    static let line: CGFloat = 560
    static let moundTop: CGFloat = 528
    static let moundAnchor = UnitPoint(x: 0.5, y: 0.6)
    /// 拔到一半時身體多寬、葉子比身體上的大多少、葉子的根比土面高多少
    static let bodyWidth: CGFloat = 230
    static let leafScale: CGFloat = 1.15
    static let leafRaise: CGFloat = 6
    /// 土塊從哪個高度噴、多扁、邊多粗
    static let clodStart: CGFloat = 552
    static let clodFlat: CGFloat = 0.8
    static let clodEdge: CGFloat = 2.5
}

/// 土堆。拉的時候跟著被拉高一點，壓下去會彈一下。
struct GardenMound: View {
    let setting: GardenSetting
    let soil: Int
    var stretch: Double = 0
    var squashedAt: Date?

    var body: some View {
        let places = setting.places
        let size = GardenArtTable.shared?.unit.mound ?? .zero
        GardenImage(
            art: setting.art, name: GardenArtName.mound(soil),
            size: CGSize(width: size.width * places.scale, height: size.height * places.scale)
        )
        .scaleEffect(
            x: 1 + stretch / GardenFeel.moundWide, y: 1 + stretch / GardenFeel.moundTall,
            anchor: GardenGround.moundAnchor
        )
        .modifier(
            GardenMoving(
                move: .squash, startedAt: squashedAt, scale: places.scale,
                anchor: GardenGround.moundAnchor
            )
        )
        .position(
            x: places.x(GardenGround.center), y: places.y(GardenGround.moundTop + size.height / 2)
        )
        .allowsHitTesting(false)
    }
}

/// 露在土外面的葉子，根部跟著身體往上走。
struct GardenLeaf: View {
    let setting: GardenSetting
    let soil: Int
    var lift: Double = 0
    var stretch: Double = 0
    let moveAt: Date?
    let move: GardenMove

    var body: some View {
        if let table = GardenArtTable.shared?.unit {
            let places = setting.places
            let bodyUnit = GardenGround.bodyWidth / GardenArtTable.canvas.width * places.scale
            let unit = bodyUnit * GardenGround.leafScale
            let root = GardenTopper.root(table)
            let rootY = places.y(GardenGround.line - lift) - GardenGround.leafRaise * bodyUnit
            GardenTopper(art: setting.art, soil: soil, unit: unit, table: table)
                .scaleEffect(
                    x: 1 - stretch / GardenFeel.leafNarrow, y: 1 + stretch / GardenFeel.leafTall,
                    anchor: root
                )
                .modifier(
                    GardenMoving(move: move, startedAt: moveAt, scale: places.scale, anchor: root)
                )
                .position(
                    x: places.x(GardenGround.center), y: rootY + GardenTopper.rise(table) * unit
                )
                .allowsHitTesting(false)
        }
    }
}

/// 噴出來的土塊。落完了整層拿掉，不會一直重畫。
struct GardenDirtLayer: View {
    let setting: GardenSetting
    let soil: Int
    let jolt: GardenJolt

    var body: some View {
        ZStack {
            ForEach(jolt.bursts) { burst in
                TimelineView(.animation) { timeline in
                    Canvas { context, _ in
                        let elapsed = timeline.date.timeIntervalSince(burst.startedAt)
                        for clod in burst.clods {
                            draw(clod, at: elapsed, in: context)
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ clod: GardenClod, at elapsed: Double, in context: GraphicsContext) {
        guard let pose = clod.pose(at: elapsed) else { return }
        let places = setting.places
        var layer = context
        layer.translateBy(
            x: places.x(GardenGround.center + CGFloat(clod.start) + pose.offsetX),
            y: places.y(GardenGround.clodStart + pose.offsetY)
        )
        layer.rotate(by: .degrees(pose.degrees))
        layer.opacity = pose.opacity
        let width = CGFloat(clod.size) * places.scale
        let height = width * GardenGround.clodFlat
        let shape = Path(
            ellipseIn: CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        )
        layer.fill(shape, with: .color(GardenSoilTone.color(soil)))
        layer.stroke(
            shape, with: .color(Color.rencan.towerOutline), lineWidth: GardenGround.clodEdge
        )
    }
}

/// 七種土噴出來的顏色：從戰場六區現成的色票裡，挑跟那種土堆的圖最接近的。
private enum GardenSoilTone {
    /// 照土的順序，每一種寫第幾區（0 起）與哪一個色
    private static let tones = firstTones + lastTones
    private static let firstTones = [(0, "FloorLine"), (0, "FloorTop"), (1, "FloorLine")]
    private static let lastTones = middleTones + [(2, "WallTop"), (0, "FloorBottom")]
    private static let middleTones = [(4, "FloorLine"), (1, "FloorBottom")]

    static func color(_ soil: Int) -> Color {
        let tone = tones[max(0, min(tones.count - 1, soil))]
        return Color.rencan.towerZone(tone.0, tone.1)
    }
}
