import XCTest

/// 支援對話的同意框：沒同意過，按傳送先跳框、框裡寫明交給誰；按「先不要」什麼都不送，打好的字留著。
/// 不按「同意並傳送」：按了會真的連到官網。這款沒有單元測試 target，所以同意這一關放在 UI 測試裡驗。
final class SupportChatConsentUITests: RencanUITestCase {
    func test沒同意過按傳送先問_先不要就留著草稿() {
        // 啟動參數蓋過 UserDefaults：模擬器上不管存過什麼，都當成還沒同意
        launch(["-rencanSeed", "demo", "-supportChat.aiConsent.rencan", "NO"])
        seeStele(timeout: 30)
        openTab("設定")
        scrollToPlace(idQuery("settings-support-chat"), "「支援對話」那一列").tap()
        tapVisibleButton("回報新問題")

        let placeholder = "寫下你的想法"
        let found = waitForAny(
            [app.textViews[placeholder], app.textFields[placeholder]], timeout: 10
        )
        guard let field = found else {
            XCTFail("沒看到支援對話的輸入框")
            return
        }
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText("test")
        // 打了字，提示文字就沒了，不能再用它找輸入框；改用框裡的字找，不管系統把它當哪一種元件
        let typed = NSPredicate(format: "value == %@", "test")
        let draft = app.descendants(matching: .any).matching(typed).firstMatch
        require(draft, "輸入框裡打好的字")
        tapButton("傳送")

        let alert = require(app.alerts["傳送前先跟你說"], "傳送前的同意框")
        for name in ["domyweb.org", "Anthropic", "Claude", "AI"] {
            let predicate = NSPredicate(format: "label CONTAINS %@", name)
            XCTAssertTrue(alert.staticTexts.matching(predicate).firstMatch.exists, "同意框沒寫到 \(name)")
        }
        require(alert.buttons["同意並傳送"], "同意框的「同意並傳送」")
        shot("支援對話-同意框")

        alert.buttons["先不要"].tap()
        XCTAssertTrue(waitUntil(timeout: 5) { !alert.exists }, "按了「先不要」，同意框還在")
        XCTAssertTrue(draft.exists, "按了「先不要」，打好的字不見了")
        XCTAssertFalse(app.staticTexts["傳送中"].exists, "沒同意卻開始傳送")
    }
}
