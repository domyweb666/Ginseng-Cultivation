import RencanCore
import SwiftUI

private enum Metrics {
    /// 返回與大標比卡片邊再縮進一點，跟第一層的大標對齊
    static let titleInset: CGFloat = 4
    /// 返回那顆的箭頭與字之間
    static let backSpacing: CGFloat = 4
}

/// 分析頁的第二層（2026-12-23 介面重排）：最上面左邊一顆返回「‹ 分析」，下面文楷大標題，再下面是內容。
/// 三頁：功法（GongView）、境界（AnalysisRealmSection）、修煉天數（AnalysisDaysSection），
/// 內容都是原本分析頁兩段裡的東西，搬過來沒有重新設計。
/// 分析頁在左右翻頁的 TabView 裡，不用系統的導覽列，返回自己畫：放在系統導覽列的位置（頁頂 44 高），
/// 大標接在它下面，落在設定頁大標的高度。
struct AnalysisDetailPage: View {
    @Environment(AppFlow.self) private var flow
    let detail: AppFlow.AnalysisDetail
    let digest: Digest

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                header
                content
            }
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.bottom, RencanLayout.sectionSpacing)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            backButton
            Text(title)
                .font(RencanType.pageTitle)
                .frame(minHeight: RencanLayout.tapTarget)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, Metrics.titleInset)
    }

    /// 回第一層。點擊範圍 44 高，寬度至少 44。
    private var backButton: some View {
        Button {
            flow.analysisDetail = nil
        } label: {
            HStack(spacing: Metrics.backSpacing) {
                Image(systemName: "chevron.left")
                    .font(RencanType.body.weight(.semibold))
                Text("分析")
                    .font(RencanType.body)
            }
            .foregroundStyle(Color.rencan.strong)
            .frame(
                minWidth: RencanLayout.tapTarget, minHeight: RencanLayout.tapTarget,
                alignment: .leading
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("回分析")
        .accessibilityIdentifier("analysis-back")
    }

    private var title: String {
        switch detail {
        case .gong:
            return "功法"
        case .realm:
            return "境界"
        case .days:
            return "修煉天數"
        }
    }

    @ViewBuilder private var content: some View {
        switch detail {
        case .gong:
            GongView(digest: digest)
        case .realm:
            AnalysisRealmSection(digest: digest)
        case .days:
            AnalysisDaysSection(digest: digest)
        }
    }
}
