import RencanCore
import SwiftUI

/// 這張圖自己的版面常數。
private enum Metrics {
    /// 最窄的手機上卡片的內寬（iPhone SE：螢幕 375 減掉兩邊頁邊與卡片內距）。
    /// 圖照這個寬來排，大手機上兩邊多出來的空白不用。
    static let budgetWidth: CGFloat = 313
    /// 功法名字離最外圈多遠
    static let labelGap: CGFloat = 6
    /// 一個字佔多寬、直寫時上下兩個字的中心距、橫寫時一行多高，都是字級的倍數
    /// （文楷的字身比字級略寬，橫寫的行高再留上下的空）
    static let charWidthRatio: CGFloat = 1.15
    static let charPitchRatio: CGFloat = 1.02
    static let lineHeightRatio: CGFloat = 1.3
    /// 字很大時最外圈至少留這麼大，再小就看不出形狀
    static let minimumRadius: CGFloat = 60
    /// 一般的圈與輻線用細淡線；「大成」那圈和最外圈用深一點的粗線，才看得出刻度（2026-12-09 改版 A：
    /// 原本五圈都是淡線，跟底色只差 1.3 倍，看不出哪圈是哪階）。
    static let minorGridWidth: CGFloat = 0.5
    static let majorGridWidth: CGFloat = 1
    /// 「大成」在 Tables.levelNames 裡的位置，也是第幾圈（跟 Digest 的 accomplishedLevel 同一個數）。
    static let accomplishedRing = 3
    static let shapeLineWidth: CGFloat = 2
    static let fillOpacity = 0.16
    static let dotSize: CGFloat = 6
    /// 沒練過的功法在軸端畫的空心點的框線
    static let hollowDotStroke: CGFloat = 1
    /// 分析頁第一層功法卡上的小雷達：外圈與形狀的線寬
    static let thumbnailLineWidth: CGFloat = 1.5
}

/// 功法雷達圖（2026-11-18 多米要的，參考足球球員的能力雷達圖）：每門功法一根軸，
/// 由內到外五圈是入門、小成、大成、圓滿、化境，點的位置是 MoveCard.score（等級加往下一階走了幾成）。
/// 軸的數量跟著傳進來的功法走（功法那一頁一次給一張），之後加功法不用改這裡。數字全部來自 Digest，這裡只畫圖。
///
/// 功法名有直寫、橫寫兩種（2026-12-15 多米：雷達分兩張，腿推拉十二門一張、居家七門一張）。
/// 十二根軸時直寫像碑文（2026-11-19 丙版），橫寫左右兩側的字會壓到外圈；七根軸橫寫放得下（2026-12-13）。
/// 每個名字照自己的方向往外推，推到字框剛好不碰外圈：字框在那個方向上有多長就推多遠，所以永遠不碰線。
/// 最外圈多大、整張圖多高，都由字級算出來，系統字調大時圖自己縮。
struct MoveRadar: View {
    let cards: [MoveCard]
    /// 功法名直寫還是橫寫
    let writesNamesVertically: Bool

    /// 跟 RencanType.radarLabel 同一個字級、同一個縮放基準，排版才算得準。
    @ScaledMetric(relativeTo: .footnote) private var labelSize = RencanType.radarLabelSize

    /// 一圈一個等級：入門到化境，未入門是圓心。
    private var ringCount: Int { Tables.levelNames.count - 1 }

    var body: some View {
        let layout = RadarLayout(
            axisCount: cards.count,
            nameBox: NameBox(labelSize: labelSize, isVertical: writesNamesVertically),
            longestName: cards.map { $0.move.artName.count }.max() ?? 0
        )
        GeometryReader { proxy in
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let dataRadii = cards.map { dataRadius($0, outer: layout.radius) }
            // 練過的點落在分數上，沒練過的落在軸端
            let dotRadii = zip(cards, dataRadii).map { $0.hasRecords ? $1 : layout.radius }
            ZStack {
                ForEach(1...ringCount, id: \.self) { ring in
                    let isMajor = isMajorRing(ring)
                    polygon(center: center, radii: ringRadii(ring, outer: layout.radius))
                        .stroke(
                            isMajor ? Color.rencan.textSecondary : Color.rencan.separator,
                            lineWidth: isMajor ? Metrics.majorGridWidth : Metrics.minorGridWidth
                        )
                }
                spokes(center: center, outer: layout.radius)
                    .stroke(Color.rencan.separator, lineWidth: Metrics.minorGridWidth)
                polygon(center: center, radii: dataRadii)
                    .fill(Color.rencan.strong.opacity(Metrics.fillOpacity))
                polygon(center: center, radii: dataRadii)
                    .stroke(Color.rencan.strong, lineWidth: Metrics.shapeLineWidth)
                ForEach(cards.indices, id: \.self) { index in
                    dot(cards[index])
                        .position(point(index, radius: dotRadii[index], center: center))
                    let nameLength = cards[index].move.artName.count
                    let distance = layout.labelDistance(index, nameLength: nameLength)
                    label(cards[index], box: layout.nameBox)
                        .position(point(index, radius: distance, center: center))
                }
            }
        }
        .frame(height: layout.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("gong-radar")
    }

    /// 練過的點畫在它的分數上（實心）；沒練過的在軸端畫一個空心點，看得出那一門還空著
    /// （2026-12-09 改版 A：原本八門的點全疊在圓心，看不出少了哪幾門）。
    @ViewBuilder
    private func dot(_ card: MoveCard) -> some View {
        if card.hasRecords {
            Circle()
                .fill(Color.rencan.strong)
                .frame(width: Metrics.dotSize, height: Metrics.dotSize)
        } else {
            Circle()
                .strokeBorder(Color.rencan.textSecondary, lineWidth: Metrics.hollowDotStroke)
                .background(Circle().fill(Color.rencan.surface))
                .frame(width: Metrics.dotSize, height: Metrics.dotSize)
        }
    }

    /// 軸端只寫功法名（文楷）：練過的深金色、還沒入門的灰色。等級看點落在第幾圈。
    /// 灰色用 textSecondary：textTertiary 只准畫裝飾，寫字對比不夠（2026-12-09 改版 A）。
    /// 直寫時一個字一格往下排。
    @ViewBuilder
    private func label(_ card: MoveCard, box: NameBox) -> some View {
        let color = card.level > 0 ? Color.rencan.strong : Color.rencan.textSecondary
        if box.isVertical {
            VStack(spacing: 0) {
                ForEach(Array(card.move.artName.enumerated()), id: \.offset) { _, character in
                    Text(String(character))
                        .font(RencanType.radarLabel)
                        .fixedSize()
                        .frame(width: box.charWidth, height: box.charPitch)
                }
            }
            .foregroundStyle(color)
        } else {
            Text(card.move.artName)
                .font(RencanType.radarLabel)
                .fixedSize()
                .foregroundStyle(color)
        }
    }

    /// 「大成」那圈和最外圈是粗深線，其他三圈是細淡線。
    private func isMajorRing(_ ring: Int) -> Bool {
        ring == Metrics.accomplishedRing || ring == ringCount
    }

    private func dataRadius(_ card: MoveCard, outer: CGFloat) -> CGFloat {
        let maxScore = Double(ringCount)
        return outer * CGFloat(max(0, min(card.score, maxScore)) / maxScore)
    }

    private func ringRadii(_ ring: Int, outer: CGFloat) -> [CGFloat] {
        let radius = outer * CGFloat(ring) / CGFloat(ringCount)
        return Array(repeating: radius, count: cards.count)
    }

    private func point(_ index: Int, radius: CGFloat, center: CGPoint) -> CGPoint {
        let direction = RadarLayout.direction(index, count: cards.count)
        return CGPoint(x: center.x + radius * direction.dx, y: center.y + radius * direction.dy)
    }

    private func polygon(center: CGPoint, radii: [CGFloat]) -> Path {
        Path { path in
            for (index, radius) in radii.enumerated() {
                let corner = point(index, radius: radius, center: center)
                if index == 0 {
                    path.move(to: corner)
                } else {
                    path.addLine(to: corner)
                }
            }
            path.closeSubpath()
        }
    }

    private func spokes(center: CGPoint, outer: CGFloat) -> Path {
        Path { path in
            for index in cards.indices {
                path.move(to: center)
                path.addLine(to: point(index, radius: outer, center: center))
            }
        }
    }

    private var accessibilityText: String {
        let parts = cards.map { "\($0.move.artName)\($0.levelName)" }
        return "功法雷達：" + parts.joined(separator: "、")
    }
}

/// 分析頁第一層功法卡上的小雷達（2026-12-23 介面重排：整張雷達退到第二層，第一層只留縮圖）。
/// 只畫最外圈與形狀，不寫字、不畫點；每門功法一根軸，全部畫在同一張（縮這麼小分兩張也看不出差別）。
/// 軸的方向、分數換成半徑的算法跟 MoveRadar 一樣。一門都沒練過時只剩外圈。純裝飾，旁白唸卡上的字。
struct MoveRadarThumbnail: View {
    let cards: [MoveCard]

    var body: some View {
        GeometryReader { proxy in
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let outer = min(proxy.size.width, proxy.size.height) / 2 - Metrics.thumbnailLineWidth
            ZStack {
                polygon(center: center, radii: cards.map { _ in outer })
                    .stroke(Color.rencan.textSecondary, lineWidth: Metrics.majorGridWidth)
                if cards.contains(where: \.hasRecords) {
                    let radii = cards.map { dataRadius($0, outer: outer) }
                    polygon(center: center, radii: radii)
                        .fill(Color.rencan.strong.opacity(Metrics.fillOpacity))
                    polygon(center: center, radii: radii)
                        .stroke(Color.rencan.strong, lineWidth: Metrics.thumbnailLineWidth)
                }
            }
        }
    }

    private func dataRadius(_ card: MoveCard, outer: CGFloat) -> CGFloat {
        let maxScore = Double(Tables.levelNames.count - 1)
        return outer * CGFloat(max(0, min(card.score, maxScore)) / maxScore)
    }

    private func polygon(center: CGPoint, radii: [CGFloat]) -> Path {
        Path { path in
            for (index, radius) in radii.enumerated() {
                let direction = RadarLayout.direction(index, count: radii.count)
                let corner = CGPoint(
                    x: center.x + radius * direction.dx, y: center.y + radius * direction.dy
                )
                if index == 0 {
                    path.move(to: corner)
                } else {
                    path.addLine(to: corner)
                }
            }
            path.closeSubpath()
        }
    }
}

/// 一個功法名的字框。直寫：寬一個字、高 n 個字；橫寫：寬 n 個字、高一行。
private struct NameBox {
    let isVertical: Bool
    let charWidth: CGFloat
    let charPitch: CGFloat
    let lineHeight: CGFloat

    init(labelSize: CGFloat, isVertical: Bool) {
        self.isVertical = isVertical
        charWidth = labelSize * Metrics.charWidthRatio
        charPitch = labelSize * Metrics.charPitchRatio
        lineHeight = labelSize * Metrics.lineHeightRatio
    }

    func size(nameLength: Int) -> CGSize {
        if isVertical {
            return CGSize(width: charWidth, height: charPitch * CGFloat(nameLength))
        }
        return CGSize(width: charWidth * CGFloat(nameLength), height: lineHeight)
    }
}

/// 雷達圖的尺寸：由字級與軸數算出最外圈半徑、整張圖的高、每個名字推多遠。
/// 名字的字框沿著軸往外推到剛好不碰外圈：
/// 推的距離 = 外圈半徑 + 間隔 + 字框在這個方向上的半長（|橫向| × 半寬 + |縱向| × 半高）。
private struct RadarLayout {
    let axisCount: Int
    let nameBox: NameBox
    let radius: CGFloat
    let height: CGFloat

    init(axisCount: Int, nameBox: NameBox, longestName: Int) {
        self.axisCount = axisCount
        self.nameBox = nameBox
        let longest = nameBox.size(nameLength: longestName)
        let half = Metrics.budgetWidth / 2
        // 每根有左右分量的軸都要塞得進卡片寬：推出去的距離 × |橫向| + 半個字框寬 ≤ 半寬，取最緊的那根
        var fitted = CGFloat.greatestFiniteMagnitude
        for index in 0..<axisCount {
            let direction = Self.direction(index, count: axisCount)
            let across = abs(direction.dx)
            guard across > 0.001 else { continue }
            let reach = (half - longest.width / 2) / across
            let room = reach - Metrics.labelGap - Self.extent(direction, longest)
            fitted = min(fitted, room)
        }
        radius = max(Metrics.minimumRadius, fitted == .greatestFiniteMagnitude ? half : fitted)
        var tallest: CGFloat = 0
        for index in 0..<axisCount {
            let direction = Self.direction(index, count: axisCount)
            let distance = radius + Metrics.labelGap + Self.extent(direction, longest)
            tallest = max(tallest, abs(direction.dy) * distance + longest.height / 2)
        }
        height = (tallest * 2).rounded(.up)
    }

    /// 第 index 根軸上，名字的中心離圓心多遠。名字比最長的短時字框比較小，推得少一點。
    func labelDistance(_ index: Int, nameLength: Int) -> CGFloat {
        let direction = Self.direction(index, count: axisCount)
        let box = nameBox.size(nameLength: nameLength)
        return radius + Metrics.labelGap + Self.extent(direction, box)
    }

    /// 第一根朝正上方，順時針排。
    static func direction(_ index: Int, count: Int) -> CGVector {
        let angle = -Double.pi / 2 + 2 * Double.pi * Double(index) / Double(max(count, 1))
        return CGVector(dx: CGFloat(cos(angle)), dy: CGFloat(sin(angle)))
    }

    /// 字框在這個方向上的半長
    private static func extent(_ direction: CGVector, _ box: CGSize) -> CGFloat {
        abs(direction.dx) * box.width / 2 + abs(direction.dy) * box.height / 2
    }
}
