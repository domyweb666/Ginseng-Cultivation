import XCTest

// 打關主（練幾組就有幾發大招，2026-12-22；12-23 起記完一筆才進來，只剩關主）：丟大招、大招丟完、
// 去睡覺、打贏的卡、從各個地方記一筆會到哪，再到設定頁把遊戲層關掉。園子畫面自己的測試在 GardenUITests。
// UI 測試模式下戰場不走時間（TowerScreen.fight），關主一打開就落地。帶 -rencanTower 時點分頁列的園子
// 直接進戰場（UITestSupport）：boss 滿血而且有招可丟、spent 招丟完了、關主剩 7 格、won 剛打贏、
// hit 停在主角打到的那一格、skill 停在一門功法打中的那一格。大招是照示範資料的組數發的。

final class TowerUITests: RencanUITestCase {
    private func openTower(_ scene: String, extra: [String] = []) {
        launch(["-rencanSeed", "demo", "-rencanTower", scene] + extra)
        seeStele(timeout: 30)
        tapTowerTab()
    }

    private func tapTowerTab() {
        requireVisible(idQuery("tab-garden"), "分頁列的園子").tap()
    }

    private func waitGone(_ identifier: String, _ what: String) {
        let query = idQuery(identifier)
        let isGone = waitUntil(timeout: 8) { self.visibleElement(in: query) == nil }
        XCTAssertTrue(isGone, "\(what)沒有收掉")
    }

    // MARK: 進戰場與回園子

    /// 從加號記第一筆：慶祝放完才進戰場，三組就有三發。
    func test從加號記完一筆慶祝放完進戰場() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        submit.tap()
        require(element(id: "celebration"), "引氣入體的慶祝", timeout: 8)
        XCTAssertFalse(element(id: "tower-place").exists, "慶祝還沒放完就進戰場了")
        passCelebration(heading: "引氣入體", shotName: "進戰場前的慶祝", sheetButton: submit)
        requireVisible(idQuery("tower-place"), "慶祝之後的戰場", timeout: 20)
        requireVisible(anyElements(containing: "腿還有 3 發"), "這一筆給的三發大招")
        shot("記完進戰場")
        requireVisible(idQuery("tower-back"), "返回鈕").tap()
        seeStele()
    }

    /// 從園子按記修煉：取消回園子；記了一筆、拿到大招就進戰場。
    func test從園子記一筆取消回園子存好進戰場() {
        launch(["-rencanGarden", "-rencanGardenHour", "3"])
        seeStele(timeout: 30)
        tapTowerTab()
        requireVisible(idQuery("garden-log"), "園子的「記修煉」", timeout: 20).tap()
        requireVisible(app.buttons.matching(named("記下")), "記一筆的表單", timeout: 20)
        tapVisibleButton("取消")
        requireVisible(idQuery("garden-log"), "取消之後回到園子", timeout: 20).tap()
        requireVisible(app.buttons.matching(named("記下")), "記一筆的表單", timeout: 20).tap()
        requireVisible(idQuery("tower-place"), "記完進戰場", timeout: 20)
        requireVisible(anyElements(containing: "腿還有 6 發"), "昨天三發加今天三發")
        shot("從園子記完進戰場")
    }

    /// 過了早上 5 點、昨天有練：園子那格有紅點；還沒 5 點沒有。
    func test有可以拔的才掛紅點() {
        launch(["-rencanGarden", "-rencanGardenHour", "3"])
        seeStele(timeout: 30)
        let early = requireVisible(idQuery("tab-garden"), "分頁列的園子")
        XCTAssertEqual(early.label, "園子")
        XCTAssertFalse(spokenValue(early).contains("可以拔"), "還沒 5 點就掛紅點")
        launch(["-rencanGarden", "-rencanGardenHour", "5"])
        seeStele(timeout: 30)
        let tab = requireVisible(idQuery("tab-garden"), "分頁列的園子")
        let hasDot = waitUntil(timeout: 10) { self.spokenValue(tab).contains("可以拔") }
        XCTAssertTrue(hasDot, "過了 5 點沒有掛紅點：\(spokenValue(tab))")
        shot("分頁列園子的紅點")
    }

    private func spokenValue(_ element: XCUIElement) -> String {
        element.value as? String ?? ""
    }

    /// 還有大招也可以先去睡；剛丟的那一發算數。
    func test去睡覺回園子丟過的不會少() {
        openTower("boss")
        let cells = requireVisible(idQuery("tower-cells"), "關主的血格", timeout: 20)
        requireVisible(idQuery("tower-slot-腿"), "腿那一顆圓鈕").tap()
        expectLabel(cells, "還剩 19 格")
        requireVisible(idQuery("tower-sleep"), "「去睡覺」").tap()
        requireVisible(idQuery("garden-back"), "園子的返回鈕", timeout: 20)
        XCTAssertFalse(element(id: "tower-place").exists, "去睡覺之後還在戰場")
        shot("去睡覺")
        requireVisible(idQuery("garden-back"), "園子的返回鈕").tap()
        seeStele()
        tapTowerTab()
        let kept = requireVisible(idQuery("tower-cells"), "再進來的血格", timeout: 20)
        XCTAssertEqual(kept.label, "還剩 19 格", "睡過之後，血格不該補回去")
    }

    // MARK: 丟大招

    /// 第一層的關主怕拉：丟拉那一排少兩格，丟腿那一排少一格。
    func test丟大招關主少幾格() {
        openTower("boss")
        let target = requireVisible(idQuery("tower-target"), "關主的名字", timeout: 20)
        XCTAssertTrue(target.label.contains("怕拉，一發兩格"), "關主那一行：\(target.label)")
        let cells = requireVisible(idQuery("tower-cells"), "關主的血格")
        XCTAssertEqual(cells.label, "還剩 20 格")
        shot("關主戰")
        let pull = requireVisible(idQuery("tower-slot-拉"), "拉那一顆圓鈕")
        XCTAssertTrue(pull.label.contains("拉還有 3 發"), "拉那一顆寫的是：\(pull.label)")
        pull.tap()
        expectLabel(cells, "還剩 18 格")
        requireVisible(idQuery("tower-slot-腿"), "腿那一顆圓鈕").tap()
        expectLabel(cells, "還剩 17 格")
        XCTAssertTrue(pull.label.contains("拉還有 2 發"), "丟過之後寫的是：\(pull.label)")
        shot("丟了兩發")
        requireVisible(idQuery("tower-back"), "返回鈕").tap()
        seeStele()
        tapTowerTab()
        let kept = requireVisible(idQuery("tower-cells"), "再進來的血格", timeout: 20)
        XCTAssertEqual(kept.label, "還剩 17 格", "離開再進來，血格不該補回去")
    }

    private func expectLabel(_ element: XCUIElement, _ label: String) {
        let isSame = waitUntil(timeout: 5) { element.label == label }
        XCTAssertTrue(isSame, "應該是「\(label)」，寫的是：\(element.label)")
    }

    /// 大招丟完，關主照樣站著；從戰場記一筆，記完回到戰場，大招補回來了。
    func test大招丟完關主還在記一筆就補回來() {
        openTower("spent")
        let cells = requireVisible(idQuery("tower-cells"), "關主的血格", timeout: 20)
        XCTAssertEqual(cells.label, "還剩 7 格")
        requireVisible(idQuery("tower-monster"), "還站著的關主")
        requireVisible(anyElements(containing: "練腿就有"), "沒有大招的圓鈕")
        let tip = requireVisible(idQuery("tower-tip"), "提示那一行")
        XCTAssertTrue(tip.label.contains("去睡覺"), "提示寫的是：\(tip.label)")
        shot("大招丟完")

        requireVisible(idQuery("tower-log-button"), "「記修煉」").tap()
        let submit = app.buttons.matching(named("記下"))
        requireVisible(submit, "記一筆的表單", timeout: 20)
        tapVisibleButton("取消")
        requireVisible(idQuery("tower-log-button"), "取消之後回到戰場", timeout: 20).tap()
        requireVisible(submit, "記一筆的表單", timeout: 20).tap()
        requireVisible(anyElements(containing: "還有 3 發"), "記完回戰場，補了 3 發", timeout: 20)
        XCTAssertEqual(requireVisible(idQuery("tower-cells"), "血格").label, "還剩 7 格")
        shot("記完回戰場")
    }

    func test打贏的卡() {
        openTower("won")
        let title = requireVisible(idQuery("tower-card-title"), "打贏的卡", timeout: 20)
        XCTAssertTrue(title.label.contains("倒了"), "卡的標題寫的是：\(title.label)")
        requireVisible(anyElements(containing: "下一隻"), "下一隻是誰")
        let soil = requireVisible(idQuery("tower-reward-soil"), "拿到的新土")
        XCTAssertTrue(soil.label.contains("掃帚土"), "第一區給的土寫的是：\(soil.label)")
        shot("打贏的卡")
        requireVisible(idQuery("tower-card-close"), "「收下」").tap()
        waitGone("tower-card-title", "打贏的卡")
    }

    /// 六境各開一次，畫面停在主角打到的那一格。
    func test六境的攻擊動畫停在打中那一格() {
        for (index, realm) in ["築基", "金丹", "元嬰", "化神", "渡劫", "飛升"].enumerated() {
            launch(["-rencanSeed", "realm\(index)", "-rencanTower", "hit"])
            seeStele(timeout: 30)
            tapTowerTab()
            let mark = requireVisible(idQuery("tower-hero-frames"), realm + "的逐格圖", timeout: 20)
            XCTAssertEqual(mark.label, "29 格", realm)
            shot("打中那一刻-" + realm)
        }
    }

    /// 十九門的特效各停在打中的那一格，點關主換下一門。
    func test十九招特效停在打中那一格() {
        openTower("skill")
        let mark = requireVisible(idQuery("tower-hero-frames"), "逐格圖", timeout: 20)
        var seen: [String] = []
        for _ in 0..<19 {
            let isNext = waitUntil(timeout: 10) {
                !mark.label.hasSuffix("格") && !seen.contains(mark.label)
            }
            XCTAssertTrue(isNext, "沒換到下一門：\(mark.label)")
            seen.append(mark.label)
            shot("招式-" + mark.label.replacingOccurrences(of: "29 格", with: ""))
            requireVisible(idQuery("tower-monster"), "關主").tap()
        }
        XCTAssertEqual(Set(seen).count, 19)
    }

    func test小螢幕關主跟按鈕不會疊在一起() {
        openTower("boss", extra: ["-rencanTowerSmall"])
        requireVisible(idQuery("tower-target"), "關主的名字", timeout: 20)
        shot("小螢幕關主戰")
        let monster = requireVisible(idQuery("tower-monster"), "關主").frame
        let slot = requireVisible(idQuery("tower-slot-腿"), "腿那一顆圓鈕").frame
        let cells = requireVisible(idQuery("tower-cells"), "血格").frame
        XCTAssertLessThanOrEqual(monster.maxY, slot.minY, "關主跟圓鈕疊在一起")
        XCTAssertGreaterThanOrEqual(monster.minY, cells.maxY, "關主跟血格疊在一起")
    }

    func test字體放到最大戰場不破版() {
        let size = "UICTContentSizeCategoryAccessibilityXXXL"
        openTower("won", extra: ["-UIPreferredContentSizeCategoryName", size])
        requireVisible(idQuery("tower-card-title"), "打贏的卡", timeout: 20)
        shot("大字打贏的卡")
        scrollToSee(idQuery("tower-card-close"), "「收下」").tap()
        waitGone("tower-card-title", "打贏的卡")
        requireVisible(idQuery("tower-log-button"), "「記修煉」")
        requireVisible(idQuery("tower-sleep"), "「去睡覺」")
        shot("大字戰場")
    }

    func test設定頁關掉之後分頁列換回週報() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openTab("設定")
        let toggle = scrollToPlace(idQuery("settings-tower"), "「園子」開關")
        XCTAssertEqual(switchValue(toggle), "1", "「園子」預設要是開的")
        tapSwitchKnob(toggle)
        confirmSwitch(toggle, becomes: "0", "「園子」")
        shot("設定頁關掉")

        openTab("境界")
        seeStele()
        let isGone = waitUntil(timeout: 5) { !self.element(id: "tab-garden").exists }
        XCTAssertTrue(isGone, "遊戲層關掉了，分頁列還有園子")
        requireVisible(idQuery("tab-週報"), "分頁列換回的週報")
        XCTAssertFalse(element(id: "realm-weekly-card").exists, "週報在分頁列，境界頁不該重複放")
        scrollToPlace(anyElements(containing: "累計修煉"), "關掉之後還在的「累計修煉」")
        shot("關掉後境界頁")
    }
}
