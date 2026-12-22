import RencanCore
import SwiftUI
import VeggieKit

/// 這一區自己的版面常數（數值跟 SettingsView 的一樣，照畫布 Settings）。
private enum Metrics {
    /// 兩組之間，跟設定頁區塊與區塊之間一樣
    static let sectionGap: CGFloat = 14
    /// 區塊標題比卡片邊再縮進一點
    static let titleInset: CGFloat = 4
    /// 卡片的左右內距
    static let cardInset: CGFloat = 16
}

/// 設定頁「支援」區（蔬菜家族共用規格，2026-11-19 加）。
/// 原本上面還有「購買」區放恢復購買，2026-12-09 付費造型拿掉、app 沒有東西可買，跟著拿掉。
/// 支援：支援對話（2026-12-20 加，寫給多米、多米在官網回覆；會連 domyweb.org，
/// 只送使用者自己寫的字、附的截圖、版本、iOS、機型、語言，不帶任何體重體脂）、
/// 意見回饋（系統寫信畫面，信末只帶版本、iOS、機型、語言，不帶任何體重體脂）、
/// 在 App Store 評分（有 Apple ID 才出現）、分享給朋友（有境界就開修煉卡，還沒有紀錄送一句介紹）。
struct SettingsSupportSection: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.openURL) private var openURL
    let digest: Digest

    @State private var isWritingMail = false
    @State private var isChatting = false
    /// 多米回了幾則還沒讀，所有回報加起來（App 回到前景時問官網、清單頁撈到時加總，SupportChatUnread 存的）
    @AppStorage(SupportChatSetup.unreadKey) private var supportUnread = 0

    private let config = VeggieConfig.rencan

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.sectionGap) {
            group(VeggieText.support) {
                if let chat = SupportChatSetup.config {
                    chatRow(chat)
                    RowDivider()
                }
                feedbackRow
                if let url = config.writeReviewURL {
                    RowDivider()
                    Link(destination: url) {
                        VeggieRow(icon: "star", title: VeggieText.rate, accessory: .external)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings-rate")
                }
                RowDivider()
                shareRow
            }
        }
    }

    private func group(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: title)
                .padding(.horizontal, Metrics.titleInset)
            VStack(alignment: .leading, spacing: 0) {
                rows()
            }
            .padding(.horizontal, Metrics.cardInset)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
        }
    }

    /// 支援對話：點了用表單彈出「我的回報」清單，表單裡再推進對話頁。
    /// 設定頁沒有導覽層（三頁是翻頁），所以照「關於」那幾頁的做法用表單，表單蓋住分頁列，不用另外藏。
    /// 有新回覆時右邊寫「2 則新回覆」。原本寄信的「意見回饋」留在下面。
    private func chatRow(_ chat: SupportChatConfig) -> some View {
        Button {
            isChatting = true
        } label: {
            VeggieRow(
                icon: "bubble.left", title: SupportChatText.title,
                value: supportUnread > 0 ? SupportChatText.unreadBadge(supportUnread) : nil,
                accessory: .push
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("settings-support-chat")
        .sheet(isPresented: $isChatting) {
            SupportChatSheet(config: chat)
        }
    }

    /// 手機有設郵件帳號就開系統寫信畫面；沒有就交給別的寄信 app（mailto），連那也沒有才說寄不出去。
    @ViewBuilder
    private var feedbackRow: some View {
        if let address = config.supportEmail {
            Button {
                writeFeedback(to: address)
            } label: {
                VeggieRow(icon: "envelope", title: VeggieText.feedback, accessory: .push)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings-feedback")
            .sheet(isPresented: $isWritingMail) {
                FeedbackMailView(recipient: address, feedback: Feedback(config: config)) {
                    isWritingMail = false
                }
                .ignoresSafeArea()
            }
        }
    }

    private func writeFeedback(to address: String) {
        if Feedback.canUseMailSheet {
            isWritingMail = true
            return
        }
        guard let url = Feedback(config: config).mailtoURL(to: address) else {
            flow.showToast(SettingsSupportText.noMailApp)
            return
        }
        openURL(url) { accepted in
            if !accepted {
                flow.showToast(SettingsSupportText.noMailApp)
            }
        }
    }

    /// 有境界碑：打開修煉卡（跟境界頁右上角同一張）。一筆紀錄都沒有就沒有卡，送 app 的一句話介紹。
    @ViewBuilder
    private var shareRow: some View {
        if digest.realm != nil {
            Button {
                flow.sheet = .shareCard
            } label: {
                VeggieRow(icon: "square.and.arrow.up", title: VeggieText.share, accessory: .push)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings-share")
        } else {
            ShareLink(item: config.shareText) {
                VeggieRow(
                    icon: "square.and.arrow.up", title: VeggieText.share, accessory: .external
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings-share")
        }
    }
}

/// 支援對話的表單：包一層導覽（清單頁還要推進對話頁），左上角「關閉」。
private struct SupportChatSheet: View {
    @Environment(\.dismiss) private var dismiss
    let config: SupportChatConfig

    var body: some View {
        NavigationStack {
            SupportChatListView(config: config, style: SupportChatSetup.style)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(SupportChatText.close) {
                            dismiss()
                        }
                        .foregroundStyle(Color.rencan.strong)
                    }
                }
        }
        .tint(Color.rencan.strong)
        .presentationDragIndicator(.visible)
    }
}

/// 支援區畫面上的字。
enum SettingsSupportText {
    static let noMailApp = "這支手機沒有可以寄信的 app"
}
