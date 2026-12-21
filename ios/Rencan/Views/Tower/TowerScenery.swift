import SwiftUI

/// 背景的版面常數，座標照介面稿：寬 390，地板線在 560。
private enum Metrics {
    static let designWidth: CGFloat = 390
    static let designFloor: CGFloat = 560
    /// 牆從設計稿的哪裡畫到哪裡（左右多畫一截，寬螢幕才不會露邊）
    static let wallLeft: CGFloat = -200
    static let wallWidth: CGFloat = 790
    static let wallTop: CGFloat = -600
    static let wallHeight: CGFloat = 1160
    static let floorHeight: CGFloat = 700
    static let floorLineWidth: CGFloat = 3
    static let floorLineOpacity: Double = 0.6
    /// 牆腳那一條的厚度
    static let skirtRise: CGFloat = 6
    static let skirtHeight: CGFloat = 10
    /// 畫布在地板線下面多留幾成螢幕高：升招式清單打開時整張往上移，下面才不會露空
    static let belowFloorRatio: CGFloat = 0.7
    /// 頂上壓一層深色，白字才讀得到
    static let shadeHeight: CGFloat = 240
    static let shadeOpacity: Double = 0.85
}

/// TowerScenery.json 裡的東西（.vibe/tools/tower_scenery.py 產的）：六區背景、四招特效的形狀。
struct TowerScenery: Decodable {
    struct Piece: Decodable {
        let color: String
        let opacity: Double
        let path: String
    }

    let floorLines: String
    let zones: [[Piece]]
    let effects: [String: String]

    /// 四招特效的形狀，每一格都要畫，先換算好。
    static let effectPaths = shared.effects.mapValues { TowerPath.path($0) }

    /// 只讀一次。讀不到就只剩牆與地板的漸層，不擋畫面；UI 測試的截圖看得出來。
    static let shared: TowerScenery = {
        let empty = TowerScenery(floorLines: "", zones: [], effects: [:])
        guard let url = Bundle.main.url(forResource: "TowerScenery", withExtension: "json") else {
            return empty
        }
        do {
            return try JSONDecoder().decode(TowerScenery.self, from: Data(contentsOf: url))
        } catch {
            return empty
        }
    }()
}

/// 把 SVG 寫法的路徑字串變成 Path。只認 M L H V C Q Z 的絕對座標。
enum TowerPath {
    static func path(_ text: String) -> Path {
        var path = Path()
        let scanner = Scanner(string: text)
        var command: Character = "M"
        var point = CGPoint.zero
        while !scanner.isAtEnd {
            // 「ZM」會一起讀到：先收尾，再照最後一個字母往下畫
            if let letters = scanner.scanCharacters(from: .uppercaseLetters) {
                if letters.contains("Z") {
                    path.closeSubpath()
                }
                command = letters.last ?? command
                if scanner.isAtEnd { break }
            }
            guard let next = segment(command, from: point, scanner: scanner, path: &path) else {
                break
            }
            point = next
        }
        return path
    }

    /// 讀一段，回傳畫到哪；數字不夠（字串壞了）回 nil。
    private static func segment(
        _ command: Character, from start: CGPoint, scanner: Scanner, path: inout Path
    ) -> CGPoint? {
        guard let first = scanner.scanDouble() else { return nil }
        if command == "H" || command == "V" {
            let end =
                command == "H" ? CGPoint(x: first, y: start.y) : CGPoint(x: start.x, y: first)
            path.addLine(to: end)
            return end
        }
        guard let second = scanner.scanDouble() else { return nil }
        let head = CGPoint(x: first, y: second)
        switch command {
        case "C":
            guard let middle = point(scanner), let end = point(scanner) else { return nil }
            path.addCurve(to: end, control1: head, control2: middle)
            return end
        case "Q":
            guard let end = point(scanner) else { return nil }
            path.addQuadCurve(to: end, control: head)
            return end
        case "L":
            path.addLine(to: head)
        default:
            path.move(to: head)
        }
        return head
    }

    private static func point(_ scanner: Scanner) -> CGPoint? {
        guard let x = scanner.scanDouble(), let y = scanner.scanDouble() else { return nil }
        return CGPoint(x: x, y: y)
    }
}

/// 戰場背景：一區一張。Assets 裡有 tower-zone1 到 tower-zone6 就用圖（圖的正中間那條橫線對地板線），
/// 沒有就照 TowerScenery.json 畫。整張只在換區時重畫一次，地板線移動時整張跟著平移。
struct TowerBackdrop: View {
    /// 第幾區，從 0 起
    let zone: Int
    /// 地板線在螢幕的哪個高度
    let floorY: CGFloat
    let size: CGSize

    var body: some View {
        ZStack(alignment: .top) {
            art
                .offset(y: floorY - size.height)
            LinearGradient(
                colors: [
                    Color.rencan.towerPlate.opacity(Metrics.shadeOpacity),
                    Color.rencan.towerPlate.opacity(0),
                ], startPoint: .top, endPoint: .bottom
            )
            .frame(height: Metrics.shadeHeight)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
        .accessibilityHidden(true)
    }

    private var imageName: String { "tower-zone" + String(zone + 1) }

    @ViewBuilder
    private var art: some View {
        if UIImage(named: imageName) != nil {
            Image(imageName)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height * 2)
        } else {
            TowerBackdropDrawing(zone: zone, size: size)
                .equatable()
        }
    }
}

/// 用程式畫的那一張。地板線固定在畫布的 size.height 那個高度。
private struct TowerBackdropDrawing: View, Equatable {
    let zone: Int
    let size: CGSize

    nonisolated static func == (left: Self, right: Self) -> Bool {
        left.zone == right.zone && left.size == right.size
    }

    var body: some View {
        Canvas { context, _ in
            let scale = max(1, size.width / Metrics.designWidth)
            context.translateBy(x: size.width / 2, y: size.height)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -Metrics.designWidth / 2, y: -Metrics.designFloor)
            drawWall(context)
            drawFloor(context)
        }
        .frame(width: size.width, height: size.height * (1 + Metrics.belowFloorRatio))
    }

    private func color(_ tone: String) -> Color {
        Color.rencan.towerZone(zone, tone)
    }

    private func drawWall(_ context: GraphicsContext) {
        let wall = CGRect(
            x: Metrics.wallLeft, y: Metrics.wallTop, width: Metrics.wallWidth,
            height: Metrics.wallHeight
        )
        let colors = Gradient(colors: [color("WallTop"), color("WallBottom")])
        context.fill(
            Path(wall),
            with: .linearGradient(
                colors, startPoint: .zero, endPoint: CGPoint(x: 0, y: Metrics.designFloor)
            )
        )
        let scenery = TowerScenery.shared
        guard scenery.zones.indices.contains(zone) else { return }
        for piece in scenery.zones[zone] {
            let fill = Color(piece.color).opacity(piece.opacity)
            context.fill(TowerPath.path(piece.path), with: .color(fill))
        }
    }

    private func drawFloor(_ context: GraphicsContext) {
        let floor = CGRect(
            x: Metrics.wallLeft, y: Metrics.designFloor, width: Metrics.wallWidth,
            height: Metrics.floorHeight
        )
        let colors = Gradient(colors: [color("FloorTop"), color("FloorBottom")])
        context.fill(
            Path(floor),
            with: .linearGradient(
                colors, startPoint: floor.origin,
                endPoint: CGPoint(x: floor.minX, y: floor.minY + Metrics.floorHeight / 2)
            )
        )
        context.stroke(
            TowerPath.path(TowerScenery.shared.floorLines),
            with: .color(color("FloorLine").opacity(Metrics.floorLineOpacity)),
            lineWidth: Metrics.floorLineWidth
        )
        let skirt = CGRect(
            x: Metrics.wallLeft, y: Metrics.designFloor - Metrics.skirtRise,
            width: Metrics.wallWidth, height: Metrics.skirtHeight
        )
        context.fill(Path(skirt), with: .color(color("Prop")))
    }
}
