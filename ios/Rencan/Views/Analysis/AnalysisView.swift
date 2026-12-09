import RencanCore
import SwiftUI

private enum Metrics {
    /// 標題比卡片邊再縮進一點，跟設定頁一樣
    static let titleInset: CGFloat = 4
    /// 大標上面留多少（2026-12-09 改版 A 由 44 改 40，大標往上 4）。設定頁還是用
    /// RencanLayout.pageTitleTopInset，所以只在這頁覆寫。
    static let pageTitleTopInset: CGFloat = 40
    /// 大標與分段那條之間。分段那條自己上下各墊 itemSpacing，加起來跟原本大標到分段的 12 一樣。
    static let titleBarGap: CGFloat = 4
    /// 黏住時那條毛玻璃往上多畫多高，蓋住狀態列後面（捲動區會把超出螢幕的部分裁掉）
    static let barOverflow: CGFloat = 120
    /// 分段那條比原本的位置往下超過這麼多，才算黏住（量位置會有零點幾的誤差）
    static let pinTolerance: CGFloat = 1
}

/// 分析頁（分頁列中間那格，照畫布 AnalysisRealm、AnalysisGong）：文楷大標題、分段切換境界／功法。
/// 境界段在 AnalysisRealmSection，功法段在 GongView，兩段拿的是同一份 Digest。
/// 分段捲過頁頂後黏在最上面，後面墊一條毛玻璃（2026-12-09 改版 A：原本分段跟著捲走，
/// 功法段很長，要換段得捲回頂端）。
struct AnalysisView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case realm = "境界"
        case gong = "功法"

        var id: String { rawValue }
    }

    /// 量大標與分段位置用的座標空間
    private static let scrollSpace = "analysis-scroll"

    let digest: Digest
    @State private var segment: Segment = .realm
    /// 分段那條黏在頂上了沒；黏住才墊毛玻璃。只在黏住與沒黏住之間切換時才改，捲動時不會每格都重畫。
    @State private var isPinned = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                header
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .padding(.bottom, Metrics.titleBarGap)
                    .background { edgeReader(\.titleBottom, edge: \.maxY) }
                Section {
                    sectionContent
                        .padding(.top, RencanLayout.groupSpacing)
                        .padding(.horizontal, RencanLayout.screenMargin)
                        .padding(.bottom, RencanLayout.sectionSpacing)
                } header: {
                    stickySegment
                }
            }
        }
        .coordinateSpace(.named(Self.scrollSpace))
        .onPreferenceChange(PinGeometryKey.self) { geometry in
            let pinned = geometry.isPinned(tolerance: Metrics.pinTolerance)
            if pinned != isPinned {
                isPinned = pinned
            }
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch segment {
        case .realm:
            AnalysisRealmSection(digest: digest)
        case .gong:
            GongView(digest: digest)
        }
    }

    /// 換頁改由底部分頁列負責，頁首是標題，右上角分享修煉卡（跟境界頁同一個位置；還沒有境界時不放）。
    private var header: some View {
        HStack {
            Text("分析")
                .font(RencanType.pageTitle)
                .padding(.horizontal, Metrics.titleInset)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if digest.realm != nil {
                ShareCardButton()
            }
        }
        .frame(minHeight: RencanLayout.tapTarget)
        .padding(.top, Metrics.pageTitleTopInset)
    }

    /// 分段那一條：上下各墊 8，捲過頁頂後黏在最上面。
    private var stickySegment: some View {
        segmentPicker
            .padding(.vertical, RencanLayout.itemSpacing)
            .padding(.horizontal, RencanLayout.screenMargin)
            .background {
                if isPinned {
                    pinnedBackdrop
                }
            }
            .background { edgeReader(\.barTop, edge: \.minY) }
    }

    /// 把這一塊在捲動區裡的上緣或下緣報上去，放進 PinGeometry 的某一欄。
    private func edgeReader(
        _ field: WritableKeyPath<PinGeometry, CGFloat?>, edge: KeyPath<CGRect, CGFloat>
    ) -> some View {
        GeometryReader { proxy in
            let frame = proxy.frame(in: .named(Self.scrollSpace))
            Color.clear.preference(
                key: PinGeometryKey.self, value: PinGeometry(field, frame[keyPath: edge])
            )
        }
    }

    /// 黏住時才墊的毛玻璃，往上延伸蓋住狀態列後面，下緣一條細線。
    /// 沒黏住時不墊，分段跟原本一樣直接放在頁底色上。
    private var pinnedBackdrop: some View {
        Rectangle()
            .fill(.regularMaterial)
            .padding(.top, -Metrics.barOverflow)
            .overlay(alignment: .bottom) {
                RowDivider()
            }
    }

    private var segmentPicker: some View {
        RencanSegmentedControl(
            title: "分析類別", options: Segment.allCases, selection: $segment
        )
    }
}

/// 判斷分段那條黏住沒要的兩個位置：大標（含底下那 4）的下緣、分段那條的上緣。
/// 沒黏住時分段那條就接在大標下面；黏住後大標繼續往上捲走，分段那條停著，所以會比大標下緣低。
private struct PinGeometry: Equatable {
    var titleBottom: CGFloat?
    var barTop: CGFloat?

    init() {}

    init(_ field: WritableKeyPath<PinGeometry, CGFloat?>, _ value: CGFloat) {
        self[keyPath: field] = value
    }

    /// 大標被懶載入的列收掉時量不到，這時大標早就捲出畫面，分段一定是黏住的。
    func isPinned(tolerance: CGFloat) -> Bool {
        guard let barTop else { return false }
        guard let titleBottom else { return true }
        return barTop > titleBottom + tolerance
    }
}

private struct PinGeometryKey: PreferenceKey {
    static let defaultValue = PinGeometry()

    /// 兩個位置各由一塊報上來，量到的欄才蓋過去。
    static func reduce(value: inout PinGeometry, nextValue: () -> PinGeometry) {
        let next = nextValue()
        if let titleBottom = next.titleBottom {
            value.titleBottom = titleBottom
        }
        if let barTop = next.barTop {
            value.barTop = barTop
        }
    }
}
