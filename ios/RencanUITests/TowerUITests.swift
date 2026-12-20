import XCTest

// 妖怪廚房（放置爬塔，2026-12-20）：境界頁的入口卡 → 爬塔主畫面（先疊閉關歸來）→ 配招式 → 洞府，
// 再到設定頁把遊戲層關掉，回境界頁入口卡不見。
// 從 `-rencanSeed demo -rencanTower waiting` 起手：示範資料加一份十層清完、停在關主前、九小時沒結算的進度
// （UITestSupport.waitingProgress）。停在第幾區照示範資料的修為算，這裡不寫死區名與數字。
// 有還沒看的閉關成果時，一點開爬塔就先疊「閉關歸來」，所以截圖的順序是閉關歸來在前、主畫面在後。
// UI 測試模式下爬塔主畫面不每秒結算（TowerView.runClock），畫面是靜的。

final class TowerUITests: RencanUITestCase {
    func test入口卡進爬塔看閉關歸來配招式洞府再關掉遊戲層() {
        launch(["-rencanSeed", "demo", "-rencanTower", "waiting"])
        seeStele(timeout: 30)
        let card = scrollToPlace(idQuery("realm-tower-card"), "境界頁的妖怪廚房入口卡")
        XCTAssertTrue(card.label.contains("妖怪廚房"), "入口卡唸的是：\(card.label)")
        let hasReturn = waitUntil(timeout: 10) { card.label.contains("閉關回來") }
        XCTAssertTrue(hasReturn, "入口卡沒寫閉關成果：\(card.label)")
        shot("境界頁入口卡")

        card.tap()
        checkReturn()
        checkMain()
        checkLineup()
        checkShop()

        tapVisibleButton("關閉")
        let sceneQuery = idQuery("tower-scene")
        let isClosed = waitUntil(timeout: 5) { self.visibleElement(in: sceneQuery) == nil }
        XCTAssertTrue(isClosed, "按了「關閉」，爬塔主畫面沒有收回去")
        turnOffInSettings()
    }

    func test帶關掉的參數開起來境界頁沒有入口卡() {
        launch(["-rencanSeed", "demo", "-rencanTower", "off"])
        seeStele(timeout: 30)
        XCTAssertFalse(element(id: "realm-tower-card").exists, "遊戲層關著，境界頁不該有入口卡")
        openTab("設定")
        let toggle = scrollToPlace(idQuery("settings-tower"), "「妖怪廚房」開關")
        XCTAssertEqual(switchValue(toggle), "0", "帶了關掉的參數，開關應該是關的")
    }

    /// 一點開爬塔先疊「閉關歸來」：四格數字、閉關上限那一行，按「收下」收掉。
    private func checkReturn() {
        requireVisible(idQuery("tower-return-title"), "閉關歸來的標題", timeout: 20)
        requireVisible(anyElements(containing: "人蔘精閉關了"), "「人蔘精閉關了多久」那一行")
        requireVisible(anyElements(containing: "打倒妖怪"), "「打倒妖怪」那一格")
        requireVisible(anyElements(containing: "不變"), "修為「不變」那一格")
        let cap = require(element(id: "tower-return-cap"), "閉關上限那一行")
        XCTAssertTrue(cap.label.contains("閉關上限"), "閉關上限那一行寫的是：\(cap.label)")
        shot("閉關歸來")
        requireVisible(idQuery("tower-return-collect"), "「收下」").tap()
        let title = idQuery("tower-return-title")
        let isGone = waitUntil(timeout: 5) { self.visibleElement(in: title) == nil }
        XCTAssertTrue(isGone, "按了「收下」，閉關歸來沒有收回去")
    }

    /// 主畫面：第幾區、戰鬥場景、狀態卡、底下兩顆鈕。
    private func checkMain() {
        let zone = requireVisible(idQuery("tower-zone"), "「第幾區」的標題")
        XCTAssertTrue(zone.label.hasPrefix("第 "), "區的標題寫的是：\(zone.label)")
        requireVisible(idQuery("tower-scene"), "戰鬥場景")
        requireVisible(idQuery("tower-status"), "狀態卡")
        requireVisible(anyElements(containing: "同門助戰"), "「同門助戰」那一格")
        requireVisible(idQuery("tower-log-button"), "「記修煉」")
        shot("爬塔主畫面")
    }

    /// 配招式：四排、這一區會遇到的三種，按「就這樣上陣」收掉。
    private func checkLineup() {
        requireVisible(idQuery("tower-lineup-button"), "「配招式」").tap()
        let note = requireVisible(idQuery("tower-lineup-note"), "配招式最下面那一句")
        XCTAssertTrue(note.label.contains("關主只看境界"), "最下面那一句寫的是：\(note.label)")
        requireVisible(anyElements(containing: "腿・範圍橫掃"), "腿那一排")
        requireVisible(anyElements(containing: "會遇到"), "「這一區會遇到」")
        shot("配招式")
        requireVisible(idQuery("tower-lineup-done"), "「就這樣上陣」").tap()
        let noteQuery = idQuery("tower-lineup-note")
        let isGone = waitUntil(timeout: 5) { self.visibleElement(in: noteQuery) == nil }
        XCTAssertTrue(isGone, "按了「就這樣上陣」，配招式沒有收回去")
    }

    /// 洞府：靈石數、十件擺設；點一件還沒換的，底下出那一顆鈕。
    private func checkShop() {
        requireVisible(idQuery("tower-shop-row"), "靈石那一列").tap()
        let stones = requireVisible(idQuery("tower-shop-stones"), "洞府上面的靈石數")
        XCTAssertTrue(stones.label.contains("靈石"), "靈石數寫的是：\(stones.label)")
        requireVisible(anyElements(containing: "已擺上"), "換過的那一件寫「已擺上」")
        requireVisible(idQuery("tower-decor-d02"), "第二件擺設").tap()
        requireVisible(anyElements(containing: "顆靈石換"), "「用幾顆靈石換」那一顆")
        shot("洞府")
        requireVisible(idQuery("tower-panel-close"), "洞府的「關閉」").tap()
        let stonesQuery = idQuery("tower-shop-stones")
        let isGone = waitUntil(timeout: 5) { self.visibleElement(in: stonesQuery) == nil }
        XCTAssertTrue(isGone, "按了「關閉」，洞府沒有收回去")
    }

    /// 設定頁把「妖怪廚房」關掉，回境界頁入口卡不見，其他照舊。
    private func turnOffInSettings() {
        openTab("設定")
        let toggle = scrollToPlace(idQuery("settings-tower"), "「妖怪廚房」開關")
        XCTAssertEqual(switchValue(toggle), "1", "「妖怪廚房」預設要是開的")
        shot("設定頁開關")
        tapSwitchKnob(toggle)
        confirmSwitch(toggle, becomes: "0", "「妖怪廚房」")

        openTab("境界")
        seeStele()
        let isGone = waitUntil(timeout: 5) { !self.element(id: "realm-tower-card").exists }
        XCTAssertTrue(isGone, "遊戲層關掉了，境界頁還有入口卡")
        scrollToPlace(anyElements(containing: "累計修煉"), "關掉之後還在的「累計修煉」")
        shot("關掉後境界頁")
    }
}
