import SwiftUI

/// 這款 app 的設定。整包模組對外只吃這一個設定和一份樣式（UpdateNoticeStyle），
/// 不碰 app 自己的型別，所以整個資料夾可以複製到別款 app。
struct UpdateNoticeConfig {
    /// 例如 org.domyweb.rencan
    let bundleId: String
    /// App Store 的國家代碼，例如 tw
    let country: String
    /// 顯示在提示裡的 app 名字
    let appName: String
    /// 存檔 key 的前綴，例如 rencan.updateNotice。每款 app 用自己的
    let keyPrefix: String
    /// 現在裝的版本（CFBundleShortVersionString）
    let currentVersion: String
    /// 新功能文字：版本號對幾條短句。這一版沒寫或是空的就不顯示「新功能」頁
    let whatsNew: [String: [String]]

    /// 執行中的 app 的版本號。讀不到是空字串，之後的比較都會當作比不了、不提示。
    static var bundleVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }
}

/// 顏色和字，從 app 自己的設計代號傳進來。
struct UpdateNoticeStyle {
    /// 卡片的底
    let surface: Color
    /// 蓋在畫面上的暗幕
    let scrim: Color
    /// 主按鈕的底、主按鈕上的字
    let accent: Color
    let onAccent: Color
    let textPrimary: Color
    let textSecondary: Color
    let separator: Color
    let titleFont: Font
    let bodyFont: Font
    let buttonFont: Font
    let footnoteFont: Font
}

/// 現在跑的是不是測試用的版本。測試開關只在這兩種版本出現：
/// Xcode 直接裝的（Debug），和 TestFlight 裝的。App Store 下載的正式版看不到。
enum UpdateNoticeBuild {
    /// TestFlight 版的收據檔名是 sandboxReceipt，App Store 版是 receipt。
    /// 用檔名判斷不用連網、也不用等 StoreKit，所以選這個做法。
    private static let testFlightReceiptName = "sandboxReceipt"

    static var isTestBuild: Bool {
        #if DEBUG
            return true
        #else
            return Bundle.main.appStoreReceiptURL?.lastPathComponent == testFlightReceiptName
        #endif
    }
}

/// 畫面上的字。
enum UpdateNoticeText {
    static let promptTitle = "有新版本"
    static let openStore = "去 App Store 更新"
    static let later = "之後再說"
    static let close = "關閉"
    static let whatsNewTitle = "新功能"
    static let whatsNewDone = "知道了"
    /// 設定頁那一列
    static let settingsTitle = "新版本提醒"
    static let debugTitle = "測試更新提示"
    static let debugFootnote = "這一區只有測試版看得到，App Store 下載的版本沒有。"
    static let simulateUpdate = "模擬有新版本"
    static let simulateWhatsNew = "模擬剛更新完"
    static let clearRecords = "清除更新提示紀錄"
    static let cleared = "紀錄清掉了，下次打開會重新查"
    /// 「模擬剛更新完」而這一版還沒寫新功能文字時用的示範句
    static let sampleNotes = ["這是示範文字：這一版還沒有寫新功能。", "寫好之後，這裡會換成真的內容。"]

    static func promptBody(appName: String, version: String) -> String {
        appName + " " + version + " 可以更新了"
    }

    static func whatsNewSubtitle(version: String) -> String {
        "版本 " + version
    }
}

/// 版面數字。
enum UpdateNoticeMetrics {
    static let cardPadding: CGFloat = 20
    static let cardCornerRadius: CGFloat = 20
    static let cardMaxWidth: CGFloat = 360
    /// 卡片離螢幕邊
    static let screenMargin: CGFloat = 24
    /// 卡片裡大塊與大塊之間
    static let sectionGap: CGFloat = 20
    /// 一塊裡面的東西之間
    static let itemGap: CGFloat = 12
    /// 標題與說明之間
    static let textGap: CGFloat = 8
    static let buttonHeight: CGFloat = 52
    static let buttonCornerRadius: CGFloat = 16
    static let secondaryButtonHeight: CGFloat = 44
    /// 點得到的最小範圍
    static let tapTarget: CGFloat = 44
    static let closeIconSize: CGFloat = 13
    /// 新功能那幾句前面的小圓點
    static let bulletSize: CGFloat = 6
    static let bulletTopInset: CGFloat = 8
    static let scrimOpacity: Double = 0.45
    static let fadeSeconds: Double = 0.2
    static let rowHeight: CGFloat = 52
    static let rowHorizontalInset: CGFloat = 16
    static let titleInset: CGFloat = 4
    /// 列與列之間的細線
    static let hairline: CGFloat = 0.5
}
