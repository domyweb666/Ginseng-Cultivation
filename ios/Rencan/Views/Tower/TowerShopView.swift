import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    static let columnCount = 2
    /// 一格裡擺設的圖多大
    static let artSize: CGFloat = 64
    /// 選中那一格的框線
    static let pickedLineWidth: CGFloat = 2
    /// 換不起時按鈕淡掉幾成
    static let disabledOpacity: Double = 0.5
}

/// 洞府（疊在爬塔主畫面上，2026-12-20）：十件擺設兩欄排，用靈石換。
/// 點一件還沒換的，底下出一顆「用 N 顆靈石換」；靈石不夠那顆按不下去，寫還差幾顆。
/// 擺設只是擺著看，不影響戰力；換不換得到、還差幾顆是 RencanCore 判的（TowerReporter.buy）。
/// 這一頁只有價格與那一顆鈕，沒有任何催人換的字。
struct TowerShopView: View {
    @Environment(TowerCenter.self) private var towers
    /// 點了哪一件（還沒換的才選得起來）。
    @State private var picked: String?
    @State private var hasFailed = false
    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: RencanLayout.groupSpacing),
        count: Metrics.columnCount
    )

    var body: some View {
        VStack(spacing: 0) {
            TowerPanelHeader(title: TowerText.shopTitle)
            ScrollView {
                VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                    Text(TowerText.stones(towers.progress.stones))
                        .font(RencanType.title3)
                        .accessibilityIdentifier("tower-shop-stones")
                    LazyVGrid(columns: columns, spacing: RencanLayout.groupSpacing) {
                        ForEach(TowerTables.decor, id: \.code) { item in
                            cell(item)
                        }
                    }
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
            if let item = pickedItem {
                buyBar(item)
            }
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.large])
    }

    /// 選中、而且還沒換到的那一件。
    private var pickedItem: TowerDecor? {
        guard let picked, !towers.progress.ownedDecor.contains(picked) else { return nil }
        return TowerTables.decor.first { $0.code == picked }
    }

    /// 一格：圖、名字、價格或「已擺上」。
    private func cell(_ item: TowerDecor) -> some View {
        let isOwned = towers.progress.ownedDecor.contains(item.code)
        let isPicked = !isOwned && picked == item.code
        let shape = RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        return Button {
            hasFailed = false
            picked = isOwned ? nil : item.code
        } label: {
            VStack(spacing: RencanLayout.itemSpacing) {
                TowerArt(code: item.code, name: item.name, size: Metrics.artSize)
                Text(item.name)
                    .font(RencanType.termBody)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
                Text(isOwned ? TowerText.owned : TowerText.price(item))
                    .font(RencanType.footnote)
                    .foregroundStyle(isOwned ? Color.rencan.strong : Color.rencan.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, RencanLayout.groupSpacing)
            .padding(.horizontal, RencanLayout.itemSpacing)
            .background(Color.rencan.surface, in: shape)
            .overlay(
                shape.strokeBorder(
                    isPicked ? Color.rencan.accent : Color.clear,
                    lineWidth: Metrics.pickedLineWidth
                )
            )
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier("tower-decor-" + item.code)
    }

    /// 底下那一顆：換得起就寫「用 N 顆靈石換」，換不起就按不下去、寫還差幾顆。
    private func buyBar(_ item: TowerDecor) -> some View {
        let preview = TowerReporter.buy(item.code, progress: towers.progress)
        return VStack(spacing: RencanLayout.itemSpacing) {
            if hasFailed {
                Text(TowerText.buyFailed)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.destructive)
            }
            if case .notEnough(let missing) = preview {
                Button(TowerText.missing(missing)) {}
                    .buttonStyle(RencanPrimaryButtonStyle())
                    .disabled(true)
                    .opacity(Metrics.disabledOpacity)
            } else {
                Button(TowerText.buy(item)) {
                    buy(item)
                }
                .buttonStyle(RencanPrimaryButtonStyle())
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.vertical, RencanLayout.groupSpacing)
        .accessibilityIdentifier("tower-shop-buy")
    }

    private func buy(_ item: TowerDecor) {
        switch towers.buy(code: item.code) {
        case .bought:
            picked = nil
        case .alreadyOwned, .notEnough, .unknown:
            hasFailed = true
        }
    }
}
