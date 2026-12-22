import RencanCore
import SwiftUI

/// 打贏的卡的版面常數。
private enum Metrics {
    static let maximumWidth: CGFloat = 340
    static let artHeight: CGFloat = 132
    static let nextBossSize: CGFloat = 56
    static let lineGap: CGFloat = 2
    static let dimOpacity: Double = 0.55
    /// 拿到的那一件：圖佔多寬；土堆再小一點，上面才放得下葉子
    static let rewardSize: CGFloat = 72
    /// 葉子的根插在土堆幾成高的地方
    static let rootShare: CGFloat = 0.7
}

/// 疊在戰場上的卡：打贏關主，拿到什麼。
struct TowerCardOverlay: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let card: TowerCard
    /// 現在打到哪（打贏之後就是下一層）
    let progress: TowerProgress
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.rencan.towerPlate.opacity(Metrics.dimOpacity)
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                content
                ScrollView { content }
            }
            .background(
                Color.rencan.canvas,
                in: RoundedRectangle(cornerRadius: RencanLayout.heroCornerRadius)
            )
            .frame(maxWidth: Metrics.maximumWidth)
            .padding(RencanLayout.screenMargin)
        }
        .foregroundStyle(Color.rencan.textPrimary)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("tower-card")
    }

    private var content: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            won(card.cleared)
        }
        .multilineTextAlignment(.center)
        .padding(RencanLayout.cardPadding)
        .frame(maxWidth: .infinity)
    }

    /// 列出是哪幾門、各幾組打倒牠的，拿到什麼，下一隻是誰、怕什麼。
    @ViewBuilder
    private func won(_ cleared: TowerProgress) -> some View {
        Image("tower-lift")
            .resizable()
            .scaledToFit()
            .frame(height: Metrics.artHeight)
            .accessibilityHidden(true)
        heading(TowerText.wonTitle(cleared))
        note(TowerText.wonNote)
        VStack(spacing: RencanLayout.itemSpacing) {
            ForEach(TowerReporter.hits(cleared), id: \.move.key) { hit in
                HStack {
                    Text(hit.move.name)
                    Spacer(minLength: RencanLayout.itemSpacing)
                    Text(TowerText.setCount(hit.count))
                        .font(RencanType.callout.monospacedDigit())
                }
                .font(RencanType.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
        .modifier(HintPanel())
        rewards
        nextBoss
        Button(TowerText.collect, action: onClose)
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("tower-card-close")
    }

    /// 新的一種土、送的擺設；多半的關主兩樣都沒有。
    @ViewBuilder private var rewards: some View {
        if let soil = card.reward.soil {
            row(TowerText.gained(soil.name), detail: TowerText.soilNote) {
                TowerSoilArt(soil: soil.index)
            }
            .accessibilityIdentifier("tower-reward-soil")
        }
        if let decor = card.reward.decor {
            row(TowerText.gained(decor.name), detail: TowerText.decorNote) {
                TowerArt(code: decor.code, name: decor.name, size: Metrics.rewardSize)
            }
            .accessibilityIdentifier("tower-reward-decor")
        }
    }

    private var nextBoss: some View {
        let zone = TowerText.zone(of: progress)
        return row(
            TowerText.nextBoss(progress), detail: TowerText.leftForNext(progress.chargeTotal)
        ) {
            TowerArt(code: zone.bossCode, name: zone.bossName, size: Metrics.nextBossSize)
        }
    }

    /// 左邊一張圖、右邊兩行字。字特別大時改成上圖下字，字才不會被擠成一行三個。
    private func row(
        _ title: String, detail: String, @ViewBuilder art: () -> some View
    ) -> some View {
        let isLarge = dynamicTypeSize.isAccessibilitySize
        let layout =
            isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: RencanLayout.itemSpacing))
            : AnyLayout(HStackLayout(spacing: RencanLayout.groupSpacing))
        return layout {
            art()
            VStack(alignment: .leading, spacing: Metrics.lineGap) {
                Text(title)
                    .font(RencanType.callout)
                note(detail)
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(RencanType.realmHeader)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("tower-card-title")
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 一種土：土堆上面長著那種土的葉子。
private struct TowerSoilArt: View {
    let soil: Int
    @State private var art = GardenArt()

    var body: some View {
        Group {
            if let table = GardenArtTable.shared?.unit {
                pieces(table)
            }
        }
        .frame(width: Metrics.rewardSize)
        .accessibilityHidden(true)
        .task {
            await art.load([GardenArtName.top(soil), GardenArtName.mound(soil)])
        }
    }

    private func pieces(_ table: GardenArtTable.Unit) -> some View {
        let unit = Metrics.rewardSize / table.mound.width
        let mound = CGSize(width: Metrics.rewardSize, height: table.mound.height * unit)
        let rootHeight = mound.height * Metrics.rootShare
        return ZStack(alignment: .bottom) {
            GardenTopper(art: art, soil: soil, unit: unit, table: table)
                .padding(.bottom, rootHeight - table.topperRoot * unit)
            GardenImage(art: art, name: GardenArtName.mound(soil), size: mound)
        }
    }
}
