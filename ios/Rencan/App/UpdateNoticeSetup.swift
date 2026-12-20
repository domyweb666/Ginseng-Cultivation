import SwiftUI
import VeggieKit

/// 人蔘修煉接上更新提示（ios/UpdateNotice/，幾款 app 共用的一包）的地方：
/// bundle id、國家、存檔 key 的前綴、人蔘修煉的顏色和字型。那一包不碰人蔘修煉的型別，值都從這裡傳進去。
/// 它每天最多問一次 App Store 最新版本是幾號（itunes.apple.com，只帶 bundle id 和國家），
/// 設定頁「產品更新」關掉就完全不連網（2026-12-20 加）。
/// 新功能文字在 App/WhatsNewNotes.swift，每次發版改那個檔。
enum UpdateNoticeSetup {
    private static let keyPrefix = "rencan.updateNotice"
    /// UI 測試用的另一份 UserDefaults，每次開 app 清空，不碰真的紀錄
    private static let uiTestSuite = "rencan.updateNotice.uitest"

    static let config = UpdateNoticeConfig(
        bundleId: "org.domyweb.rencan", country: "tw", appName: VeggieConfig.rencan.name,
        keyPrefix: keyPrefix, currentVersion: UpdateNoticeConfig.bundleVersion,
        whatsNew: WhatsNewNotes.byVersion
    )

    /// 顏色只從 Color.rencan 拿。暗幕用陰影那個顏色，深淺色都是深的。
    static let style = UpdateNoticeStyle(
        surface: Color.rencan.surface,
        scrim: Color.rencan.shadow,
        accent: Color.rencan.accent,
        onAccent: Color.rencan.onAccent,
        textPrimary: Color.rencan.textPrimary,
        textSecondary: Color.rencan.textSecondary,
        separator: Color.rencan.separator,
        titleFont: RencanType.title3,
        bodyFont: RencanType.body,
        buttonFont: RencanType.callout,
        footnoteFont: RencanType.footnote
    )

    /// 設定頁「產品更新」開關讀寫的 key
    static let enabledKey = UpdateNoticeRecords.enabledKey(keyPrefix: keyPrefix)

    /// 測試開關「模擬有新版本」時，按「前往 App Store」開的頁面：
    /// 人蔘修煉在 App Store 的頁面，還沒有 Apple ID 就開 App Store 首頁。
    static var simulatedStoreURL: URL? {
        VeggieConfig.rencan.appStoreURL ?? URL(string: "https://apps.apple.com/tw/")
    }

    /// UI 測試不寫進真的 UserDefaults，每次從乾淨狀態開始。
    @MainActor
    static func makeCenter() -> UpdateNoticeCenter {
        UpdateNoticeCenter(config: config, defaults: defaults)
    }

    @MainActor private static var defaults: UserDefaults {
        guard UITestSupport.isUITest, let scratch = UserDefaults(suiteName: uiTestSuite) else {
            return .standard
        }
        scratch.removePersistentDomain(forName: uiTestSuite)
        return scratch
    }

    /// 設定頁最下面要不要放測試開關：只有 Debug 版與 TestFlight 版放，App Store 下載的正式版不放。
    /// UI 測試預設也不放（設定頁的截圖才跟正式版一樣），帶 -rencanUpdateNoticeTools 的那支測試例外。
    @MainActor static var showsDebugTools: Bool {
        guard UpdateNoticeBuild.isTestBuild else {
            return false
        }
        return !UITestSupport.isUITest || UITestSupport.showsUpdateNoticeTools
    }
}
