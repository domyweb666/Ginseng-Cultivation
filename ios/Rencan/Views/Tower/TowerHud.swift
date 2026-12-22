import RencanCore
import SwiftUI

/// 戰場上面那一塊的版面常數，照介面稿。
private enum Metrics {
    static let margin: CGFloat = 16
    static let backCircle: CGFloat = 36
    static let circleOpacity: Double = 0.55
    static let capsuleOpacity: Double = 0.8
    static let capsuleHeight: CGFloat = 36
    static let gemSize: CGFloat = 14
    static let lineGap: CGFloat = 4
    /// 打小怪時那張小卡：關主的頭像、內距、圓角
    static let bossIcon: CGFloat = 46
    static let huntPadding: CGFloat = 8
    static let huntCorner: CGFloat = 16
    static let healthHeight: CGFloat = 20
    static let barSeconds: Double = 0.15
    /// 關主的格子：正常大小、小卡上的小格子
    static let cells = TowerCellSize(height: 26, padding: 4, gap: 2, corner: 10)
    static let smallCells = TowerCellSize(height: 14, padding: 2, gap: 1, corner: 6)
    static let cellCorner: CGFloat = 3
    static let emptyCellOpacity: Double = 0.11
}

/// 關主血格的一種大小。
private struct TowerCellSize {
    let height: CGFloat
    let padding: CGFloat
    let gap: CGFloat
    let corner: CGFloat
}

/// 戰場上面那一塊：返回、打到哪、靈石（點了進洞府）。下面看眼前是誰：
/// 關主寫牠怕什麼、還剩幾格；小怪上面多一張小卡，寫再打幾隻遇到關主。
struct TowerHud: View {
    let battle: TowerBattle
    /// 畫面上站著的是誰（關主躲起來的那一下，戰鬥已經換成小怪）
    let target: TowerTarget
    /// 關主還剩幾格（打中那一刻才扣，比戰鬥算的晚一點）、剛掉正在閃白的幾格
    let cells: Int
    let flashedCells: Int
    let onBack: () -> Void
    let onShop: () -> Void

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            topRow
            // 兩種疊在一起、只露一種，高度不變，換成關主那一下妖怪才不會跳
            ZStack(alignment: .top) {
                huntBlock
                    .opacity(target.isBoss ? 0 : 1)
                    .accessibilityHidden(target.isBoss)
                bossBlock
                    .opacity(target.isBoss ? 1 : 0)
                    .accessibilityHidden(!target.isBoss)
            }
        }
        .foregroundStyle(Color.rencan.towerInk)
        .padding(.horizontal, Metrics.margin)
    }

    /// 關主剛倒下、還沒換場時照打倒前的寫。
    private var progress: TowerProgress { battle.shownProgress }

    private var topRow: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(RencanType.headline)
                    .frame(width: Metrics.backCircle, height: Metrics.backCircle)
                    .background(
                        Color.rencan.towerPlate.opacity(Metrics.circleOpacity), in: Circle()
                    )
                    .frame(width: RencanLayout.tapTarget, height: RencanLayout.tapTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(TowerText.back)
            .accessibilityIdentifier("tower-back")
            Text(TowerText.place(progress))
                .font(RencanType.towerPlace)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("tower-place")
            Spacer(minLength: 0)
            purse
        }
    }

    /// 靈石膠囊，點了進洞府。
    private var purse: some View {
        Button(action: onShop) {
            HStack(spacing: RencanLayout.itemSpacing) {
                TowerGem(side: Metrics.gemSize)
                Text(TowerText.number(progress.stones))
                    .font(RencanType.callout.monospacedDigit())
                Text(TowerText.shopTitle)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.bright)
            }
            .fixedSize()
            .padding(.horizontal, RencanLayout.groupSpacing)
            .frame(minHeight: Metrics.capsuleHeight)
            .background(
                Color.rencan.towerPlate.opacity(Metrics.capsuleOpacity), in: Capsule()
            )
            .frame(minHeight: RencanLayout.tapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(TowerText.purseSpoken(progress.stones))
        .accessibilityIdentifier("tower-purse")
    }

    // MARK: 打小怪

    private var huntBlock: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            huntCard
            Text(target.name)
                .font(RencanType.headline)
                .lineLimit(1)
                .accessibilityLabel(TowerText.targetSpoken(target, progress: progress))
                .accessibilityIdentifier("tower-target")
            healthBar
        }
    }

    /// 「再打 3 隻就遇到鐵鍋大王，牠怕拉」與牠剩下的格子。
    private var huntCard: some View {
        let zone = TowerText.zone(of: progress)
        return HStack(spacing: RencanLayout.itemSpacing) {
            TowerArt(code: zone.bossCode, name: zone.bossName, size: Metrics.bossIcon)
            VStack(alignment: .leading, spacing: Metrics.lineGap) {
                Text(TowerText.hunt(progress))
                    .font(RencanType.footnote.weight(.semibold))
                    .lineLimit(2)
                    // 高度不讓：不然版面一擠，字會先被縮小
                    .fixedSize(horizontal: false, vertical: true)
                cellBar(Metrics.smallCells)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Metrics.huntPadding)
        .background(
            Color.rencan.towerPlate.opacity(Metrics.capsuleOpacity),
            in: RoundedRectangle(cornerRadius: Metrics.huntCorner)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TowerText.hunt(progress))
        .accessibilityIdentifier("tower-hunt")
    }

    private var healthBar: some View {
        Text(TowerText.number(battle.health))
            .font(RencanType.footnote.weight(.bold).monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: Metrics.healthHeight)
            .background {
                bar(battle.healthFraction, fill: healthFill)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.healthSpoken(battle))
            .accessibilityIdentifier("tower-health")
    }

    private var healthFill: LinearGradient {
        LinearGradient(
            colors: [Color.rencan.towerHealthTop, Color.rencan.towerHealthBottom],
            startPoint: .top, endPoint: .bottom
        )
    }

    // MARK: 關主

    private var bossBlock: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RencanLayout.itemSpacing) { bossTexts }
                VStack(spacing: Metrics.lineGap) { bossTexts }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.targetSpoken(target, progress: progress))
            .accessibilityIdentifier("tower-target")
            VStack(alignment: .trailing, spacing: Metrics.lineGap) {
                cellBar(Metrics.cells)
                Text(TowerText.cellsLeft(cells))
                    .font(RencanType.footnote.weight(.semibold).monospacedDigit())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.cellsLeft(cells))
            .accessibilityIdentifier("tower-cells")
        }
    }

    @ViewBuilder private var bossTexts: some View {
        Text(target.name)
            .font(RencanType.headline)
            .fixedSize()
        Text(TowerText.weakness(progress))
            .font(RencanType.caption)
            .foregroundStyle(Color.rencan.cardText)
            .fixedSize()
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(Color.rencan.cardBase, in: Capsule())
    }

    /// 二十格血。剛掉的那幾格先變白，再空掉。
    private func cellBar(_ size: TowerCellSize) -> some View {
        HStack(spacing: size.gap) {
            ForEach(0..<TowerTables.bossCells, id: \.self) { index in
                RoundedRectangle(cornerRadius: Metrics.cellCorner)
                    .fill(cellFill(index))
            }
        }
        .padding(size.padding)
        .frame(height: size.height)
        .background(
            Color.rencan.towerPlate.opacity(Metrics.capsuleOpacity),
            in: RoundedRectangle(cornerRadius: size.corner)
        )
    }

    private func cellFill(_ index: Int) -> AnyShapeStyle {
        if index < cells {
            return AnyShapeStyle(healthFill)
        }
        let isFlashing = index < cells + flashedCells
        let ink = Color.rencan.towerInk
        return AnyShapeStyle(isFlashing ? ink : ink.opacity(Metrics.emptyCellOpacity))
    }

    private func bar(_ share: Double, fill: some ShapeStyle) -> some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Color.rencan.towerPlate)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(fill)
                        .frame(width: proxy.size.width * max(0, min(1, share)))
                        .animation(.linear(duration: Metrics.barSeconds), value: share)
                }
                .clipShape(Capsule())
        }
    }
}

/// 靈石的小菱形。
struct TowerGem: View {
    let side: CGFloat

    var body: some View {
        // 轉 45 度之後對角線剛好是 side
        let edge = side * CGFloat(0.5).squareRoot()
        return Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.rencan.towerStoneLight, Color.rencan.towerStoneDark],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            )
            .frame(width: edge, height: edge)
            .rotationEffect(.degrees(45))
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}
