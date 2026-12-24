import XCTest

// 園子（練完種下、隔天早上來拔，2026-12-23）。-rencanGarden 自己塞一套資料：昨天一筆腿、拔過 11 隻、
// 有兩種土；-rencanGardenHour 指定現在幾點，3 點還不能拔（看園子、晚上、換土），8 點可以拔。
// 測試模式下東西都不動，點一下土堆算拔一下；真的往上拖也要拔得出來，另外測一次。
// 2026-12-23 介面重排：園子是分頁列上的一頁（沒有返回鈕，離開是點別的分頁），底下固定一條「打關主」，
// 沒大招也在；園子裡的「記修煉」拿掉了，記一筆用分頁列的加號。

final class GardenUITests: RencanUITestCase {
    private func openGarden(hour: Int, extra: [String] = []) {
        launch(["-rencanGarden", "-rencanGardenHour", String(hour)] + extra)
        seeStele(timeout: 30)
        openGardenPage()
    }

    /// 園子那一頁還在，而且分頁列選中的是園子。
    private func expectGardenPage(_ what: String) {
        requireVisible(idQuery("garden-title"), what, timeout: 20)
        let tab = requireVisible(idQuery("tab-garden"), "分頁列的園子")
        XCTAssertTrue(waitUntil(timeout: 5) { tab.isSelected }, "\(what)：分頁列選中的不是園子")
    }

    private func expectTip(_ words: String) {
        let tip = requireVisible(idQuery("garden-tip"), "下面那一行字")
        let isSame = waitUntil(timeout: 5) { tip.label == words }
        XCTAssertTrue(isSame, "應該是「\(words)」，寫的是：\(tip.label)")
    }

    /// 點三下，拔出來。
    private func pullOut() {
        let soil = requireVisible(idQuery("garden-pull"), "可以拔的土堆", timeout: 20)
        soil.tap()
        expectTip("鬆了，再拔")
        soil.tap()
        expectTip("快出來了")
        soil.tap()
        requireVisible(idQuery("garden-keep"), "「放進園子」")
        requireVisible(idQuery("garden-name"), "拔到誰")
    }

    private func closePanel() {
        requireVisible(idQuery("garden-panel-close"), "表單的「關閉」").tap()
        let isGone = waitUntil(timeout: 8) {
            self.visibleElement(in: self.idQuery("garden-panel-title")) == nil
        }
        XCTAssertTrue(isGone, "表單沒有收掉")
    }

    func test園子與圖鑑() {
        openGarden(hour: 3)
        requireVisible(idQuery("garden-bed"), "還在睡的那塊土")
        expectTip("早上 5 點以後來拔")
        shot("園子")
        requireVisible(idQuery("garden-pet-0"), "最近拔的那隻").tap()
        shot("點一隻看幾年")
        requireVisible(idQuery("garden-dex"), "圖鑑").tap()
        requireVisible(idQuery("garden-panel-title"), "圖鑑的標題")
        shot("圖鑑")
        closePanel()
        // 沒有返回鈕了：點別的分頁離開，再點回來還是園子
        openTab("境界")
        seeStele()
        openGardenPage()
        requireVisible(idQuery("garden-bed"), "再進來還在睡的那塊土")
    }

    func test晚上換一塊土() {
        openGarden(hour: 3)
        requireVisible(idQuery("garden-bed"), "還在睡的那塊土").tap()
        let change = requireVisible(idQuery("garden-soil"), "「換一塊土」")
        shot("晚上")
        for (index, name) in ["菜園土", "掃帚土"].enumerated() {
            change.tap()
            let row = requireVisible(idQuery("garden-soil-\(index)"), name)
            if index == 0 {
                shot("換土")
            }
            row.tap()
            requireVisible(anyElements(containing: "睡在" + name), "換好的「睡在\(name)」")
        }
        // 晚上那一頁也有「打關主」，排在「換一塊土／回園子」下面
        let leave = requireVisible(idQuery("garden-leave"), "「回園子」")
        let fight = requireVisible(idQuery("garden-fight"), "晚上的「打關主」")
        XCTAssertLessThanOrEqual(leave.frame.maxY, fight.frame.minY, "「回園子」跟「打關主」疊在一起")
        leave.tap()
        // 圖鑑鈕只有平常的園子有
        requireVisible(idQuery("garden-dex"), "回到園子")
    }

    func test早上拔出來放進園子() {
        openGarden(hour: 8)
        expectTip("抓住葉子，往上拔")
        shot("早上")
        pullOut()
        let name = requireVisible(idQuery("garden-name"), "拔到誰")
        XCTAssertTrue(name.label.contains("還挖到水缸土"), "第 12 隻要送土，唸的是：\(name.label)")
        // 哪一隻照真的日期決定，十天裡有一天會是偷睡的小怪，小怪沒有年份
        let isAged = name.label.contains("滿 100 年了") || name.label.contains("偷睡")
        XCTAssertTrue(isAged, "差十年的拔出來要滿一百年，唸的是：\(name.label)")
        shot("拔出來")
        XCTAssertNil(visibleElement(in: idQuery("garden-fight")), "等著放進園子時不該有「打關主」")
        requireVisible(idQuery("garden-keep"), "「放進園子」").tap()
        requireVisible(idQuery("garden-pet-0"), "剛放進來的那隻")
        expectTip("水缸大王怕推，練推一發算兩發")
        shot("放進園子")
        openTab("境界")
        seeStele()
        openGardenPage()
        requireVisible(idQuery("garden-dex"), "再進來是園子", timeout: 20)
        XCTAssertNil(visibleElement(in: idQuery("garden-pull")), "同一塊土不該再拔一次")
    }

    /// 手指不放開，一路往上拉。
    func test往上拖也拔得出來() {
        openGarden(hour: 8)
        let soil = requireVisible(idQuery("garden-pull"), "可以拔的土堆", timeout: 20)
        let from = soil.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        let target = from.withOffset(CGVector(dx: 0, dy: -450))
        from.press(
            forDuration: 0.1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.2
        )
        requireVisible(idQuery("garden-keep"), "拖出來之後的「放進園子」")
    }

    /// 昨天那三組有三發大招：副標寫還有幾發，點了進戰場；戰場按返回，回到園子那一頁。
    func test有大招時從園子進戰場返回回園子() {
        openGarden(hour: 3)
        let fight = requireVisible(idQuery("garden-fight"), "「打關主」", timeout: 20)
        XCTAssertEqual(fight.label, "打關主")
        let isCounted = waitUntil(timeout: 5) { self.spokenValue(fight) == "還有 3 發大招" }
        XCTAssertTrue(isCounted, "打關主那一條的副標是：\(spokenValue(fight))")
        fight.tap()
        requireVisible(idQuery("tower-cells"), "關主的血格", timeout: 20)
        requireVisible(idQuery("tower-back"), "戰場的返回鈕").tap()
        expectGardenPage("從戰場返回後的園子")
    }

    /// 沒有大招（`-rencanSeed away`：修煉都在 40 天前，最近七天沒有可以發的）：「打關主」照樣在，
    /// 副標寫怎麼拿；點了進得了戰場，返回回到園子那一頁。
    func test沒大招打關主也在點了進戰場返回回園子() {
        launch(["-rencanSeed", "away"])
        seeStele(timeout: 30)
        openGardenPage()
        let fight = requireVisible(idQuery("garden-fight"), "沒大招時的「打關主」", timeout: 20)
        XCTAssertEqual(fight.label, "打關主")
        XCTAssertEqual(spokenValue(fight), "練一組就有一發大招")
        shot("沒大招的園子")
        fight.tap()
        requireVisible(idQuery("tower-place"), "沒大招也進得去的戰場", timeout: 20)
        requireVisible(anyElements(containing: "練腿就有"), "沒有大招的圓鈕")
        shot("沒大招進戰場")
        requireVisible(idQuery("tower-back"), "戰場的返回鈕").tap()
        expectGardenPage("從戰場返回後的園子")
    }

    private func spokenValue(_ element: XCUIElement) -> String {
        element.value as? String ?? ""
    }

    func test小螢幕不會擠在一起() {
        openGarden(hour: 3, extra: ["-rencanTowerSmall"])
        let bed = requireVisible(idQuery("garden-bed"), "還在睡的那塊土").frame
        let tip = requireVisible(idQuery("garden-tip"), "下面那一行字").frame
        XCTAssertLessThanOrEqual(bed.maxY, tip.minY, "土堆跟下面的字疊在一起")
        let fight = requireVisible(idQuery("garden-fight"), "「打關主」").frame
        XCTAssertLessThanOrEqual(tip.maxY, fight.minY, "下面的字跟「打關主」疊在一起")
        // 分頁列浮在這一頁上面，「打關主」要整條在它上方；加號比分頁列再高出一截
        XCTAssertLessThanOrEqual(fight.maxY, tabBarTop, "「打關主」被分頁列蓋到")
        let plus = requireVisible(idQuery("log-plus"), "分頁列的加號").frame
        XCTAssertLessThanOrEqual(fight.maxY, plus.minY, "「打關主」被加號蓋到")
        shot("小螢幕園子")
    }

    func test小螢幕拔出來() {
        openGarden(hour: 8, extra: ["-rencanTowerSmall"])
        shot("小螢幕早上")
        pullOut()
        shot("小螢幕拔出來")
    }

    func test字體放到最大不破版() {
        let size = "UICTContentSizeCategoryAccessibilityXXXL"
        openGarden(hour: 8, extra: ["-UIPreferredContentSizeCategoryName", size])
        shot("大字早上")
        pullOut()
        shot("大字拔出來")
        requireVisible(idQuery("garden-keep"), "「放進園子」").tap()
        let fight = requireVisible(idQuery("garden-fight"), "「打關主」").frame
        XCTAssertLessThanOrEqual(fight.maxY, tabBarTop, "字放到最大，「打關主」被分頁列蓋到")
        shot("大字園子")
    }
}
