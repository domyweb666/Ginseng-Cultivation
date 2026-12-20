import SwiftUI

/// 設定頁最下面的測試開關，三顆按鈕：模擬有新版本、模擬剛更新完、清除更新提示紀錄。
/// 放不放由 app 決定：只在 UpdateNoticeBuild.isTestBuild 是 true 時放（Debug 版與 TestFlight 版），
/// App Store 下載的正式版不放。
struct UpdateNoticeDebugSection: View {
    let center: UpdateNoticeCenter
    let style: UpdateNoticeStyle
    /// 「模擬有新版本」時按「前往 App Store」要開的頁面
    let storeURL: URL
    @State private var hasCleared = false

    var body: some View {
        VStack(alignment: .leading, spacing: UpdateNoticeMetrics.textGap) {
            Text(UpdateNoticeText.debugTitle)
                .font(style.footnoteFont)
                .foregroundStyle(style.textSecondary)
                .padding(.horizontal, UpdateNoticeMetrics.titleInset)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                row(UpdateNoticeText.simulateUpdate, identifier: "update-notice-simulate-update") {
                    center.simulateUpdate(storeURL: storeURL)
                }
                divider
                row(UpdateNoticeText.simulateWhatsNew, identifier: "update-notice-simulate-new") {
                    center.simulateWhatsNew()
                }
                divider
                row(UpdateNoticeText.clearRecords, identifier: "update-notice-clear") {
                    center.clearRecords()
                    hasCleared = true
                }
            }
            .padding(.horizontal, UpdateNoticeMetrics.rowHorizontalInset)
            .background(
                style.surface,
                in: RoundedRectangle(cornerRadius: UpdateNoticeMetrics.cardCornerRadius)
            )
            Text(hasCleared ? UpdateNoticeText.cleared : UpdateNoticeText.debugFootnote)
                .font(style.footnoteFont)
                .foregroundStyle(style.textSecondary)
                .padding(.horizontal, UpdateNoticeMetrics.titleInset)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(style.separator)
            .frame(height: UpdateNoticeMetrics.hairline)
    }

    private func row(
        _ title: String, identifier: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(style.bodyFont)
                .foregroundStyle(style.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: UpdateNoticeMetrics.rowHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
