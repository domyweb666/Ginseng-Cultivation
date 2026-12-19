import XCTest

/// 暫時的：走一遍支援對話並截圖，不按傳送（後面接的是正式資料庫）。看完就刪。
final class SupportShotsUITests: RencanUITestCase {
    private func snap(_ name: String) throws {
        let env = ProcessInfo.processInfo.environment
        let mode = env["SHOT_MODE"] ?? "light"
        let png = XCUIScreen.main.screenshot().pngRepresentation
        let dir = URL(fileURLWithPath: env["RENCAN_SCREENSHOT_DIR"] ?? NSTemporaryDirectory())
        try png.write(to: dir.appendingPathComponent("\(mode)-\(name).png"))
    }

    func test支援對話截圖() throws {
        let isLarge = ProcessInfo.processInfo.environment["SHOT_MODE"] == "large"
        launch(["-rencanSeed", "demo", "-AppleLanguages", "(zh-Hant)", "-AppleLocale", "zh_TW"])
        XCTAssertTrue(tabButtons.firstMatch.waitForExistence(timeout: 60), "分頁列沒出來")
        openTab("設定")

        let rows = idQuery("settings-support-chat")
        var drags = 0
        while drags < 30 {
            if let row = visibleElement(in: rows), row.frame.midY < app.frame.height * 0.65 { break }
            scrollDown()
            drags += 1
        }
        let row = requireVisible(rows, "「支援對話」那一列")
        try snap("1-settings")
        row.tap()

        let newTicket = app.buttons.matching(named("回報新問題"))
        requireVisible(newTicket, "「回報新問題」")
        waitUntil(timeout: 2) { false }
        try snap("2-list")
        if isLarge {
            scrollDown()
            try snap("2b-list-scrolled")
            scrollUp()
            scrollUp()
        }
        requireVisible(newTicket, "「回報新問題」").tap()

        let fields = app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN {49, 52}"))
        let field = requireVisible(fields, "輸入框")
        waitUntil(timeout: 2) { false }
        try snap("3-new")
        if isLarge {
            scrollDown()
            try snap("3b-new-scrolled")
        }
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "鍵盤沒出來")
        field.typeText("週報的字有點小，晚上看不清楚\n第二行")
        waitUntil(timeout: 2) { false }
        try snap("4-typing")
        XCTAssertTrue(app.buttons["傳送"].firstMatch.isEnabled, "打了字，傳送鍵還是不能按")
        XCTAssertTrue(app.buttons["附上截圖"].firstMatch.exists, "沒有附圖鈕")

        app.navigationBars.buttons.firstMatch.tap()
        requireVisible(newTicket, "返回後的清單")
        waitUntil(timeout: 2) { false }
        try snap("5-list-back")
        tapButton("關閉")
        XCTAssertTrue(waitUntil(timeout: 8) { !newTicket.firstMatch.exists }, "按了關閉，表單沒收")
        requireVisible(rows, "返回後的設定頁")
        waitUntil(timeout: 1) { false }
        try snap("6-settings-back")
    }
}
