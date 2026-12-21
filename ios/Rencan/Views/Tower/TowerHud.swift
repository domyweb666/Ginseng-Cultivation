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
    static let pipHeight: CGFloat = 6
    static let pipMaxWidth: CGFloat = 18
    static let pipGap: CGFloat = 4
    static let pipOpacity: Double = 0.35
    static let bossIcon: CGFloat = 26
    static let healthHeight: CGFloat = 20
    static let healthInset: CGFloat = 2
    static let timerHeight: CGFloat = 6
    static let barSeconds: Double = 0.15
}

/// 戰場上面那一塊：返回、打到哪、靈石（點了進洞府）、這一層打倒幾隻、眼前這一隻叫什麼、怕什麼、
/// 還剩多少血、關主限時。
struct TowerHud: View {
    let battle: TowerBattle
    /// 血條要畫的血量（招式打中那一格才扣，比戰鬥算的晚一點）
    let health: Double
    let onBack: () -> Void
    let onShop: () -> Void

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            topRow
            floorRow
            targetRow
            healthBar
            timerBar
        }
        .foregroundStyle(Color.rencan.towerInk)
        .padding(.horizontal, Metrics.margin)
    }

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
            Text(TowerText.place(battle.progress))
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
                Text(TowerText.number(battle.progress.stones))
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
        .accessibilityLabel(TowerText.purseSpoken(battle.progress.stones))
        .accessibilityIdentifier("tower-purse")
    }

    /// 十格加關主的頭像。
    private var floorRow: some View {
        HStack(spacing: Metrics.pipGap) {
            ForEach(0..<TowerTables.killsPerFloor, id: \.self) { index in
                Capsule()
                    .fill(pipColor(index))
                    .frame(maxWidth: Metrics.pipMaxWidth)
                    .frame(height: Metrics.pipHeight)
            }
            TowerArt(code: zone.bossCode, name: zone.bossName, size: Metrics.bossIcon)
                .padding(.leading, Metrics.pipGap)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TowerText.killsSpoken(battle.progress))
    }

    private func pipColor(_ index: Int) -> Color {
        let isDone = index < battle.progress.killsInFloor
        return isDone
            ? Color.rencan.bright : Color.rencan.towerPlate.opacity(Metrics.pipOpacity)
    }

    private var zone: TowerZone {
        let zones = TowerTables.zones
        return zones[max(0, min(zones.count - 1, battle.progress.zone))]
    }

    private var targetRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: RencanLayout.itemSpacing) { targetTexts }
            VStack(spacing: Metrics.pipGap) { targetTexts }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TowerText.targetSpoken(battle.target))
        .accessibilityIdentifier("tower-target")
    }

    @ViewBuilder private var targetTexts: some View {
        Text(battle.target.name)
            .font(RencanType.headline)
            .fixedSize()
        Text(TowerText.tag(battle.target))
            .font(RencanType.caption)
            .foregroundStyle(Color.rencan.onBright)
            .fixedSize()
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(Color.rencan.cardBase, in: Capsule())
    }

    private var healthBar: some View {
        Text(TowerText.number(health))
            .font(RencanType.footnote.weight(.bold).monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: Metrics.healthHeight)
            .background {
                bar(
                    health / max(1, battle.target.maximumHealth),
                    fill: LinearGradient(
                        colors: [Color.rencan.towerHealthTop, Color.rencan.towerHealthBottom],
                        startPoint: .top, endPoint: .bottom
                    )
                )
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TowerText.healthSpoken(battle))
            .accessibilityIdentifier("tower-health")
    }

    /// 關主限時。打小怪時留著位置不畫，換成關主那一下版面才不會跳。
    private var timerBar: some View {
        let share = Double(battle.bossBeatsLeft) / Double(TowerTables.bossBeats)
        return bar(share, fill: Color.rencan.bright)
            .frame(height: Metrics.timerHeight)
            .opacity(battle.target.isBoss ? 1 : 0)
            .accessibilityHidden(true)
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
