import RencanCore
import SwiftUI

/// 圖鑑的版面常數。
private enum Metrics {
    static let columnCount = 3
    static let artWidth: CGFloat = 76
    static let artPixels = 260
    /// 還沒拔到的只看得到影子
    static let shadowOpacity: Double = 0.2
    static let changeSeconds: Double = 0.25
}

/// 園子圖鑑：上面選哪一種土，下面照腿、推、拉、居家各三種。拔到的亮、還沒的只有影子；
/// 還沒拿到的土只寫要打倒誰。
struct GardenDexView: View {
    @Environment(TowerCenter.self) private var towers
    @State private var picked: Int?
    @State private var art = GardenArt(maximumPixels: Metrics.artPixels)
    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: RencanLayout.itemSpacing),
        count: Metrics.columnCount
    )

    var body: some View {
        VStack(spacing: 0) {
            GardenPanelHeader(title: GardenText.dexTitle)
            soilPicker
            ScrollView {
                Group {
                    if isLocked {
                        Text(GardenText.locked(soil))
                            .font(RencanType.body)
                            .foregroundStyle(Color.rencan.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, RencanLayout.portraitSize.height / 2)
                            .accessibilityIdentifier("garden-dex-locked")
                    } else {
                        groups
                    }
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
        }
        .foregroundStyle(Color.rencan.textPrimary)
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.large])
        .task(id: index) { await loadArt() }
        .onDisappear { art.release() }
    }

    /// 一開始看最近拔到的那種土，才不會一打開整頁都是影子。
    private var index: Int {
        picked ?? towers.progress.picked.last { $0.monster == nil }?.soil ?? 0
    }

    private var soil: GardenSoil {
        let soils = GardenTables.soils
        return soils[max(0, min(soils.count - 1, index))]
    }

    private var isLocked: Bool { index >= GardenEngine.soilCount(towers.progress) }

    private func loadArt() async {
        guard !isLocked else { return }
        await art.load(GardenTables.kinds.flatMap { GardenArtName.parts(of: sample($0)) })
    }

    // MARK: 選土

    /// 七種排不進一行，左右捲。
    private var soilPicker: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: RencanLayout.itemSpacing) {
                    ForEach(GardenTables.soils, id: \.index) { item in
                        soilButton(item)
                            .id(item.index)
                    }
                }
                .padding(.horizontal, RencanLayout.screenMargin)
            }
            .onAppear { proxy.scrollTo(index, anchor: .center) }
        }
        .padding(.bottom, RencanLayout.groupSpacing)
    }

    private func soilButton(_ item: GardenSoil) -> some View {
        let isPicked = item.index == index
        return Button {
            picked = item.index
        } label: {
            Text(item.name)
                .font(RencanType.callout)
                .foregroundStyle(isPicked ? Color.rencan.onAccent : Color.rencan.textPrimary)
                .fixedSize()
                .padding(.horizontal, RencanLayout.groupSpacing)
                .frame(minHeight: RencanLayout.tapTarget)
                .background(
                    isPicked ? Color.rencan.accent : Color.rencan.surfaceMuted, in: Capsule()
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.snappy(duration: Metrics.changeSeconds), value: isPicked)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier("garden-dex-soil-" + String(item.index))
    }

    // MARK: 十二格

    private var groups: some View {
        let rows = GardenEngine.dex(towers.progress, soil: index)
        return VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
            ForEach(MoveGroup.allCases, id: \.self) { group in
                VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
                    Text(GardenText.grownBy(group))
                        .font(RencanType.termBody)
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: columns, spacing: RencanLayout.itemSpacing) {
                        ForEach(rows.filter { $0.kind.group == group }, id: \.kind.code) { row in
                            cell(row)
                        }
                    }
                }
            }
        }
    }

    private func cell(_ row: GardenDexRow) -> some View {
        let isFound = row.count >= 1
        let years = GardenEngine.years(
            towers.progress, group: row.kind.group, slot: row.kind.slot
        )
        return VStack(spacing: RencanLayout.itemSpacing) {
            GardenCreature(art: art, sprout: sample(row.kind), width: Metrics.artWidth)
                .brightness(isFound ? 0 : -1)
                .compositingGroup()
                .opacity(isFound ? 1 : Metrics.shadowOpacity)
            Text(isFound ? GardenText.kindName(row.kind, soil: soil) : GardenText.notFound)
                .font(RencanType.footnote)
                .foregroundStyle(isFound ? Color.rencan.textPrimary : Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
            if isFound {
                Text(GardenText.years(years))
                    .font(RencanType.footnote.monospacedDigit())
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
        .padding(.vertical, RencanLayout.groupSpacing)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            isFound ? Color.rencan.surface : Color.rencan.surfaceMuted,
            in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(GardenText.kindSpoken(row, soil: soil, years: years))
    }

    private func sample(_ kind: GardenKind) -> GardenSprout {
        GardenSprout(
            day: "", group: kind.group, slot: kind.slot, soil: index,
            face: kind.slot % GardenTables.faceCount
        )
    }
}

/// 園子疊上來的表單最上面那一列：左邊「關閉」、中間標題。只收掉自己這一層，不動 flow.sheet。
struct GardenPanelHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String

    var body: some View {
        ZStack {
            Text(title)
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("garden-panel-title")
            HStack {
                Button(GardenText.close) { dismiss() }
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.strong)
                    .frame(minHeight: RencanLayout.tapTarget)
                    .accessibilityIdentifier("garden-panel-close")
                Spacer()
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.sectionSpacing)
        .padding(.bottom, RencanLayout.itemSpacing)
    }
}
