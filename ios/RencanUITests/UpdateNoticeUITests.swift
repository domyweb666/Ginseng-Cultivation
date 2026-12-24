import XCTest

// 更新提示（ios/UpdateNotice/）：設定頁「一般」區的「新版本提醒」開關，
// 和設定頁最下面的測試開關叫出來的兩張卡（有新版本、新功能）。
// 測試模式不連網，卡片只會由測試開關叫出來；帶 -rencanUpdateNoticeTools 設定頁才放測試開關。
// 不點「去 App Store 更新」：會跳出 app。

final class UpdateNoticeUITests: RencanUITestCase {
    func test測試開關叫出有新版本與新功能兩張卡() {
        launch(["-rencanSeed", "demo", "-rencanUpdateNoticeTools"])
        seeStele(timeout: 30)
        openTab("設定")

        let toggle = scrollToPlace(idQuery("settings-update-notice"), "「新版本提醒」開關")
        XCTAssertEqual(switchValue(toggle), "1", "「新版本提醒」預設要是開的")
        shot("設定頁-產品更新開關")

        scrollToSee(idQuery("update-notice-simulate-update"), "「模擬有新版本」那一列", maxDrags: 12)
        // 剛看到時可能只露出第一列，再捲一次到底，三列都在分頁列上面
        scrollDown()
        shot("設定頁-測試開關")
        requireVisible(idQuery("update-notice-simulate-update"), "「模擬有新版本」那一列").tap()
        requireVisible(idQuery("update-notice-open-store"), "提示卡上的「去 App Store 更新」")
        seeText("有新版本")
        shot("有新版本提示卡")
        requireVisible(idQuery("update-notice-later"), "提示卡上的「之後再說」").tap()
        let isPromptGone = waitUntil(timeout: 5) { !self.element(id: "update-notice-later").exists }
        XCTAssertTrue(isPromptGone, "按了「之後再說」，提示卡沒有關掉")

        requireVisible(idQuery("update-notice-simulate-new"), "「模擬剛更新完」那一列").tap()
        requireVisible(idQuery("update-notice-whats-new-done"), "新功能卡上的「知道了」")
        seeText("新功能")
        shot("新功能卡")
        requireVisible(idQuery("update-notice-close"), "新功能卡右上角的關閉").tap()
        let isNewGone = waitUntil(timeout: 5) {
            !self.element(id: "update-notice-whats-new-done").exists
        }
        XCTAssertTrue(isNewGone, "按了右上角的關閉，新功能卡沒有關掉")
    }

    func test平常設定頁沒有測試開關() {
        openDemoSettings()
        scrollToSee(idQuery("veggie-version"), "頁尾的版本號", maxDrags: 12)
        scrollDown()
        XCTAssertFalse(element(id: "update-notice-simulate-update").exists, "沒帶啟動參數時不該有測試開關")
    }
}
