import RencanCore
import SwiftUI

/// 「打關主」那一條的版面常數。
private enum Metrics {
    static let artSize: CGFloat = 40
    static let height: CGFloat = 56
    static let margin: CGFloat = 16
    static let titleGap: CGFloat = 2
}

/// 固定在園子最下面、分頁列上方的「打關主」（2026-12-23 介面重排）。有沒有大招都進得了戰場，
/// 沒有的時候副標寫怎麼拿。壓在場景上，所以整條是實心的深棕底；左邊是現在這一區的關主。
struct GardenFightBar: View {
    @Environment(TowerCenter.self) private var towers
    @Environment(AppFlow.self) private var flow

    var body: some View {
        let zone = TowerText.zone(of: towers.progress)
        let note = GardenText.fightNote(towers.progress.chargeTotal)
        let shape = RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
        Button {
            flow.openFight()
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                TowerArt(code: zone.bossCode, name: zone.bossName, size: Metrics.artSize)
                VStack(alignment: .leading, spacing: Metrics.titleGap) {
                    Text(GardenText.fightTitle)
                        .font(RencanType.headline)
                    Text(note)
                        .font(RencanType.footnote)
                        .foregroundStyle(Color.rencan.towerCrit)
                }
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
            }
            .foregroundStyle(Color.rencan.towerInk)
            .padding(.horizontal, Metrics.margin)
            .padding(.vertical, RencanLayout.itemSpacing)
            .frame(maxWidth: .infinity, minHeight: Metrics.height)
            .background(Color.rencan.towerPlate, in: shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(GardenText.fightTitle)
        .accessibilityValue(note)
        .accessibilityIdentifier("garden-fight")
    }
}
