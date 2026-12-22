import XCTest

/// 三頁外框：打開停在境界頁；底部分頁列四格（境界、分析、妖怪廚房、設定），三頁左右滑也換得了；
/// 中間的加號在別頁也開得了記一筆修煉。
/// 帶 `-rencanSeed profile`（已填身高與性別），不然會停在第一次打開那頁。
final class ShellUITests: RencanUITestCase {
    func test分頁列換頁() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        let tabs = tabButtons
        XCTAssertEqual(
            tabs.allElementsBoundByIndex.map(\.label), ["境界", "分析", "妖怪廚房", "設定"],
            "分頁列由左到右應該是境界、分析、妖怪廚房、設定"
        )
        XCTAssertTrue(tabs.matching(named("境界")).firstMatch.isSelected, "打開時選中的不是境界")
        shot("境界頁")

        // 分析頁：切到功法段（分段是 app 自己畫的，靠識別碼 segment- 跟分頁列的「境界」分開找）
        openTab("分析")
        let gong = app.buttons.matching(identifier: "segment-功法")
        let realm = app.buttons.matching(identifier: "segment-境界")
        let gongSegment = requireVisible(gong, "分析頁分段的「功法」")
        XCTAssertGreaterThanOrEqual(gongSegment.frame.height, 44, "分段不到 44 點高")
        gongSegment.tap()
        seeText("功法雷達")
        shot("分析頁功法段")
        XCTAssertTrue(gong.firstMatch.isSelected, "點了「功法」，它沒有變成選中")
        requireVisible(realm, "分析頁分段的「境界」").tap()

        // 分頁列中間的加號：不在境界頁也開得了記一筆修煉
        tapVisibleButton("記一筆修煉")
        require(app.buttons["記下"], "按加號開的記一筆表單")
        shot("分析頁按加號開記一筆")
        tapButton("取消")
        requireVisible(gong, "關掉表單後的分析頁")

        // 妖怪廚房：全螢幕打開，返回之後還在原本那一頁
        requireVisible(idQuery("tab-妖怪廚房"), "分頁列的妖怪廚房").tap()
        let back = requireVisible(idQuery("tower-back"), "戰場的返回鈕", timeout: 20)
        shot("還沒修煉就打開妖怪廚房")
        back.tap()
        requireVisible(gong, "從戰場返回後的分析頁")

        // 設定頁
        openTab("設定")
        seeText("身體")
        shot("設定頁")

        openTab("境界")
        seeText("還沒開始修煉")
        shot("回到境界頁")
    }

    /// 2026-11-18 多米要的：左右滑換頁，分頁列跟著換選中的那格。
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
        seeStele()
    }

    /// 遊戲層關掉：分頁列那格換回週報，境界頁不重複放入口卡。新手點開是空狀態。
    func test遊戲層關掉分頁列換回週報() {
        launch(["-rencanSeed", "profile", "-rencanTower", "off"])
        seeText("還沒開始修煉", timeout: 30)
        XCTAssertFalse(element(id: "tab-妖怪廚房").exists, "遊戲層關著，分頁列不該有妖怪廚房")
        requireVisible(idQuery("tab-週報"), "分頁列的週報").tap()
        requireVisible(idQuery("weekly-report"), "週報")
        shot("週報-空狀態")
        tapVisibleButton("關閉")
        seeText("還沒開始修煉")
    }

    private func tabSelected(_ label: String) -> Bool {
        app.buttons.matching(identifier: "tab-\(label)").firstMatch.isSelected
    }
}
