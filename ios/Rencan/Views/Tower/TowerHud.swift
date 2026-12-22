import RencanCore
import SwiftUI

/// 戰場上面那一塊的版面常數，照介面稿。
private enum Metrics {
    static let margin: CGFloat = 16
    static let backCircle: CGFloat = 36
    static let circleOpacity: Double = 0.55
    static let lineGap: CGFloat = 4
    /// 關主的二十格血
    static let cellsHeight: CGFloat = 26
    static let cellsPadding: CGFloat = 4
    static let cellGap: CGFloat = 2
    static let cellsCorner: CGFloat = 10
    static let cellCorner: CGFloat = 3
    static let cellsOpacity: Double = 0.8
    static let emptyCellOpacity: Double = 0.11
}

/// 戰場上面那一塊：返回、第幾層，下面寫關主怕什麼、還剩幾格。
struct TowerHud: View {
    let battle: TowerBattle
    /// 關主還剩幾格（打中那一刻才扣，比戰鬥算的晚一點）、剛掉正在閃白的幾格
    let cells: Int
    let flashedCells: Int
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            topRow
            bossBlock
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
        }
    }

    // MARK: 關主

    private var bossBlock: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RencanLayout.itemSpacing) { bossTexts }
                VStack(spacing: Metrics.lineGap) { bossTexts }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.targetSpoken(battle.target, progress: progress))
            .accessibilityIdentifier("tower-target")
            VStack(alignment: .trailing, spacing: Metrics.lineGap) {
                cellBar
                Text(TowerText.cellsLeft(cells))
                    .font(RencanType.footnote.weight(.semibold).monospacedDigit())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.cellsLeft(cells))
            .accessibilityIdentifier("tower-cells")
        }
    }

    @ViewBuilder private var bossTexts: some View {
        Text(battle.target.name)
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
    private var cellBar: some View {
        HStack(spacing: Metrics.cellGap) {
            ForEach(0..<TowerTables.bossCells, id: \.self) { index in
                RoundedRectangle(cornerRadius: Metrics.cellCorner)
                    .fill(cellFill(index))
            }
        }
        .padding(Metrics.cellsPadding)
        .frame(height: Metrics.cellsHeight)
        .background(
            Color.rencan.towerPlate.opacity(Metrics.cellsOpacity),
            in: RoundedRectangle(cornerRadius: Metrics.cellsCorner)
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

    private var healthFill: LinearGradient {
        LinearGradient(
            colors: [Color.rencan.towerHealthTop, Color.rencan.towerHealthBottom],
            startPoint: .top, endPoint: .bottom
        )
    }
}
