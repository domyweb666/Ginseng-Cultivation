import SwiftUI
import VeggieKit

/// 人蔘修煉接上支援對話（ios/SupportChat/，從豆鍵整包搬來，不改內容）的地方：
/// app 代號、官網網址、人蔘修煉的顏色和字型。那一包不碰人蔘修煉的型別，值都從這裡傳進去。
/// 只連 domyweb.org，使用者自己按傳送才送出（2026-12-20 加）。app 另一個會連網的是更新提示（App/UpdateNoticeSetup.swift）。
enum SupportChatSetup {
    /// 網址寫錯時是 nil，設定頁就不出現那一列
    static let config = URL(string: "https://domyweb.org").map {
        SupportChatConfig(
            appSlug: VeggieConfig.rencan.slug, baseURL: $0, appName: VeggieConfig.rencan.name
        )
    }

    /// 顏色只從 Color.rencan 拿。停用的字（還不能按的傳送鍵）用 textTertiary：
    /// 那格本來就只給不用讀清楚的東西，人蔘修煉沒有另外的「停用」色。
    static let style = SupportChatStyle(
        canvas: Color.rencan.canvas,
        surface: Color.rencan.surface,
        surfaceMuted: Color.rencan.surfaceMuted,
        separator: Color.rencan.separator,
        fieldBorder: Color.rencan.fieldBorder,
        accent: Color.rencan.accent,
        onAccent: Color.rencan.onAccent,
        textPrimary: Color.rencan.textPrimary,
        textSecondary: Color.rencan.textSecondary,
        textDisabled: Color.rencan.textTertiary,
        destructive: Color.rencan.destructive,
        titleFont: RencanType.title2,
        bodyFont: RencanType.body,
        footnoteFont: RencanType.footnote
    )

    /// 設定頁那一列讀的未讀數
    static let unreadKey = SupportChatUnread.storageKey(appSlug: VeggieConfig.rencan.slug)

    /// App 打開、回到前景時問一次有沒有新回覆；還沒送過訊息就不連網，失敗就算了
    @MainActor
    static func refreshUnread() async {
        guard let config else {
            return
        }
        await SupportChatUnread.refresh(config: config)
    }
}
