import XCTest

/// 四頁外框（2026-12-23 介面重排）：打開停在境界頁；底部分頁列四格（境界、園子、分析、設定），
/// 境界、分析、設定三頁左右滑也換得了，園子只能點分頁列進出、進去之後分頁列還在；
/// 中間的加號在別頁也開得了記一筆修煉。
/// 帶 `-rencanSeed profile`（已填身高與性別），不然會停在第一次打開那頁。
final class ShellUITests: RencanUITestCase {
    func test分頁列換頁() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        let tabs = tabButtons
        XCTAssertEqual(
            tabs.allElementsBoundByIndex.map(\.label), ["境界", "園子", "分析", "設定"],
            "分頁列由左到右應該是境界、園子、分析、設定"
        )
        XCTAssertTrue(tabs.matching(named("境界")).firstMatch.isSelected, "打開時選中的不是境界")
        shot("境界頁")

        // 分析頁：第一層是四張卡，整張都按得到
        openTab("分析")
        let gong = idQuery("analysis-card-gong")
        let gongCard = requireVisible(gong, "分析頁第一層的功法卡")
        XCTAssertGreaterThanOrEqual(gongCard.frame.height, 44, "功法卡不到 44 點高")
        shot("分析頁")

        // 分頁列中間的加號：不在境界頁也開得了記一筆修煉
        tapVisibleButton("記一筆修煉")
        require(app.buttons["記下"], "按加號開的記一筆表單")
        shot("分析頁按加號開記一筆")
        tapButton("取消")
        requireVisible(gong, "關掉表單後的分析頁")

        // 園子：真的一頁，分頁列與加號都還在，點別格就離開
        openGardenPage()
        XCTAssertEqual(tabButtons.count, 4, "園子頁上分頁列少了格子")
        requireVisible(idQuery("log-plus"), "園子頁上的加號")
        shot("還沒修煉就打開園子")

        // 設定頁
        openTab("設定")
        seeText("身體")
        let title = idQuery("garden-title")
        let isGardenGone = waitUntil(timeout: 5) { self.visibleElement(in: title) == nil }
        XCTAssertTrue(isGardenGone, "點了分頁列的設定，園子還蓋在上面")
        shot("設定頁")

        openTab("境界")
        seeText("還沒開始修煉")
        shot("回到境界頁")
    }

    /// 2026-11-18 多米要的：左右滑換頁，分頁列跟著換選中的那格。
    /// 園子不在左右滑裡（拔小人蔘是往上拉，放一起會誤觸）：從境界往左滑到的是分析。
    func test左右滑換頁() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        app.swipeLeft()
        XCTAssertTrue(waitUntil(timeout: 5) { self.tabSelected("分析") }, "從境界往左滑沒到分析")
        shot("往左滑到分析")
        app.swipeLeft()
        XCTAssertTrue(waitUntil(timeout: 5) { self.tabSelected("設定") }, "從分析往左滑沒到設定")
        seeText("身體")
        shot("往左滑到設定")
        app.swipeRight()
        XCTAssertTrue(waitUntil(timeout: 5) { self.tabSelected("分析") }, "從設定往右滑沒回分析")
    }

    /// 週報（2026-12-15 加）：示範資料有修煉，上一週練幾天看今天星期幾，長的、短的、回來卡都可能，
    /// 這裡只確認看得到那一頁，長相看截圖。
    func test週報頁() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        let card = scrollToPlace(idQuery("realm-weekly-card"), "境界頁的週報入口卡")
        shot("境界頁的週報入口卡")
        card.tap()
        requireVisible(idQuery("weekly-report"), "週報")
        shot("週報")
        scrollDown()
        shot("週報-往下捲")
        tapVisibleButton("關閉")
        requireVisible(idQuery("realm-weekly-card"), "關掉週報後的境界頁")
    }

    private func tabSelected(_ label: String) -> Bool {
        app.buttons.matching(identifier: "tab-\(label)").firstMatch.isSelected
    }
}
