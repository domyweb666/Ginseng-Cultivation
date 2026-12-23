import RencanCore
import SwiftUI

private enum Metrics {
    /// 標題比卡片邊再縮進一點，跟設定頁一樣
    static let titleInset: CGFloat = 4
    /// 大標上面留多少（2026-12-09 改版 A 由 44 改 40，大標往上 4）。設定頁還是用
    /// RencanLayout.pageTitleTopInset，所以只在這頁覆寫。
    static let pageTitleTopInset: CGFloat = 40
}

/// 分析頁（分頁列上的「分析」）。2026-12-23 介面重排（多米定案）分兩層：
/// 第一層是文楷大標題加四張結論卡（AnalysisCards：功法、境界、修煉天數、成就），不用捲、每張先講答案；
/// 點功法、境界、修煉天數進第二層（AnalysisDetailPage），圖表與清單都在那裡；成就那張直接彈出所有成就。
/// 原本是分段切換境界／功法、分段黏在頁頂（2026-12-09 改版 A），這次整套拿掉，雷達退到第二層。
/// 這一頁在左右翻頁的 TabView 裡，不能再包一層系統的導覽，所以第二層是同一頁換內容：
/// 在哪一層記在 AppFlow.analysisDetail（nil 是第一層），再點一次分頁列的「分析」會回第一層。
/// 兩層各自一個捲動區，換過去都從頂端開始。
struct AnalysisView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let digest: Digest

    var body: some View {
        ZStack {
            if let detail = flow.analysisDetail {
                AnalysisDetailPage(detail: detail, digest: digest)
                    .id(detail)
                    .transition(.opacity)
            } else {
                overview
                    .transition(.opacity)
            }
        }
        .animation(layerAnimation, value: flow.analysisDetail)
    }

    /// 兩層之間淡入淡出；開了減少動態效果就直接換。
    private var layerAnimation: Animation? {
        reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds)
    }

    /// 第一層：大標、四張卡。卡與大標之間 12，跟原本大標到分段的距離一樣。
    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                header
                AnalysisCards(digest: digest)
            }
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.bottom, RencanLayout.sectionSpacing)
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
}
