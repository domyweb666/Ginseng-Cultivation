import XCTest

// 妖怪廚房（練幾組就有幾發大招，2026-12-22）：分頁列 → 你回來了 → 戰場 → 洞府 → 記修煉再回戰場，
// 丟大招、大招丟完、打贏的卡各開一次，再到設定頁把遊戲層關掉。
// UI 測試模式下戰場不走時間（TowerScreen.fight），要看哪一刻用 -rencanTower 指定（UITestSupport）：
// hit 停在第一劍打中的那一格、skill 停在一門功法打中的那一格、away 離開九小時、boss 關主在場而且有招可丟、
// spent 招丟完了、關主躲著剩 7 格、won 剛打贏。大招是照示範資料的組數發的。

final class TowerUITests: RencanUITestCase {
    private func openTower(_ scene: String, extra: [String] = []) {
        launch(["-rencanSeed", "demo", "-rencanTower", scene] + extra)
        seeStele(timeout: 30)
        tapTowerTab()
    }

    private func tapTowerTab() {
        requireVisible(idQuery("tab-妖怪廚房"), "分頁列的妖怪廚房").tap()
    }

    private func waitGone(_ identifier: String, _ what: String) {
        let query = idQuery(identifier)
        let isGone = waitUntil(timeout: 8) { self.visibleElement(in: query) == nil }
        XCTAssertTrue(isGone, "\(what)沒有收掉")
    }

    func test分頁列進去看離線成果進洞府記修煉() {
        launch(["-rencanSeed", "demo", "-rencanTower", "away"])
        seeStele(timeout: 30)
        let tab = requireVisible(idQuery("tab-妖怪廚房"), "分頁列的妖怪廚房")
        let hasCount = waitUntil(timeout: 10) { self.spokenValue(tab).contains("發大招") }
        XCTAssertTrue(hasCount, "分頁列沒有寫還有幾發：\(spokenValue(tab))")
        shot("分頁列的妖怪廚房")
        tab.tap()
        let title = requireVisible(idQuery("tower-card-title"), "「你回來了」", timeout: 20)
        XCTAssertEqual(title.label, "你回來了")
        requireVisible(anyElements(containing: "離開 9 小時"), "離開多久那一行")
        requireVisible(anyElements(containing: "最多幫你算"), "離線上限那一行")
        shot("你回來了")
        requireVisible(idQuery("tower-card-close"), "「收下」").tap()
        waitGone("tower-card-title", "「你回來了」")

        let place = requireVisible(idQuery("tower-place"), "打到哪一層")
        XCTAssertTrue(place.label.contains("層"), "打到哪一層寫的是：\(place.label)")
        shot("戰場")
        checkShop()

        requireVisible(idQuery("tower-log-button"), "「記修煉」").tap()
        requireVisible(app.buttons.matching(named("記下")), "記一筆的表單", timeout: 20)
        tapVisibleButton("取消")
        requireVisible(idQuery("tower-place"), "取消之後回到戰場", timeout: 20)
        requireVisible(idQuery("tower-back"), "返回鈕").tap()
        seeStele()
    }

    private func spokenValue(_ element: XCUIElement) -> String {
        element.value as? String ?? ""
    }

    /// 洞府：靈石數、十件擺設；點一件還沒換的，底下出那一顆鈕。
    private func checkShop() {
        requireVisible(idQuery("tower-purse"), "靈石膠囊").tap()
        let stones = requireVisible(idQuery("tower-shop-stones"), "洞府上面的靈石數")
        XCTAssertTrue(stones.label.contains("靈石"), "靈石數寫的是：\(stones.label)")
        requireVisible(anyElements(containing: "已擺上"), "換過的那一件寫「已擺上」")
        requireVisible(idQuery("tower-decor-d02"), "第二件擺設").tap()
        shot("洞府")
        requireVisible(idQuery("tower-panel-close"), "洞府的「關閉」").tap()
        waitGone("tower-shop-stones", "洞府")
    }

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

    /// 大招丟完，關主躲著、換小怪；記一筆之後回到戰場，大招補回來了。
    func test大招丟完關主躲起來記一筆就補回來() {
        openTower("spent")
        let hunt = requireVisible(idQuery("tower-hunt"), "關主躲著那張小卡", timeout: 20)
        XCTAssertTrue(hunt.label.contains("躲著，還剩 7 格"), "小卡寫的是：\(hunt.label)")
        requireVisible(anyElements(containing: "練腿就有"), "沒有大招的圓鈕")
        shot("大招丟完")
        let health = requireVisible(idQuery("tower-health"), "小怪的血條")
        let before = health.label
        for _ in 0..<3 {
            requireVisible(idQuery("tower-monster"), "小怪").tap()
        }
        let isHurt = waitUntil(timeout: 5) { health.label != before }
        XCTAssertTrue(isHurt, "點了小怪，血沒有少：\(before)")

        requireVisible(idQuery("tower-log-button"), "「記修煉」").tap()
        let submit = app.buttons.matching(named("記下"))
        requireVisible(submit, "記一筆的表單", timeout: 20).tap()
        requireVisible(anyElements(containing: "還有 3 發"), "記完回戰場，補了 3 發", timeout: 20)
        let cells = requireVisible(idQuery("tower-cells"), "關主出來了")
        XCTAssertEqual(cells.label, "還剩 7 格")
        shot("記完回戰場")
    }

    func test打贏的卡() {
        openTower("won")
        let title = requireVisible(idQuery("tower-card-title"), "打贏的卡", timeout: 20)
        XCTAssertTrue(title.label.contains("倒了"), "卡的標題寫的是：\(title.label)")
        requireVisible(anyElements(containing: "下一隻"), "下一隻是誰")
        shot("打贏的卡")
        requireVisible(idQuery("tower-card-close"), "「收下靈石」").tap()
        waitGone("tower-card-title", "打贏的卡")
    }

    /// 六境各開一次，畫面停在第一劍打中的那一格。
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

    /// 十九門的特效各停在打中的那一格，點妖怪換下一門。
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
            requireVisible(idQuery("tower-monster"), "妖怪").tap()
        }
        XCTAssertEqual(Set(seen).count, 19)
    }

    func test小螢幕妖怪跟按鈕不會疊在一起() {
        openTower("boss", extra: ["-rencanTowerSmall"])
        requireVisible(idQuery("tower-target"), "關主的名字", timeout: 20)
        shot("小螢幕關主戰")
        let monster = requireVisible(idQuery("tower-monster"), "妖怪").frame
        let slot = requireVisible(idQuery("tower-slot-腿"), "腿那一顆圓鈕").frame
        let cells = requireVisible(idQuery("tower-cells"), "血格").frame
        XCTAssertLessThanOrEqual(monster.maxY, slot.minY, "妖怪跟圓鈕疊在一起")
        XCTAssertGreaterThanOrEqual(monster.minY, cells.maxY, "妖怪跟血格疊在一起")
    }

    func test小螢幕打小怪() {
        openTower("spent", extra: ["-rencanTowerSmall"])
        let health = requireVisible(idQuery("tower-health"), "小怪的血條", timeout: 20).frame
        shot("小螢幕打小怪")
        let monster = requireVisible(idQuery("tower-monster"), "小怪").frame
        XCTAssertGreaterThanOrEqual(monster.minY, health.maxY, "小怪跟血條疊在一起")
    }

    func test字體放到最大戰場不破版() {
        let size = "UICTContentSizeCategoryAccessibilityXXXL"
        openTower("won", extra: ["-UIPreferredContentSizeCategoryName", size])
        requireVisible(idQuery("tower-card-title"), "打贏的卡", timeout: 20)
        shot("大字打贏的卡")
        scrollToSee(idQuery("tower-card-close"), "「收下靈石」").tap()
        waitGone("tower-card-title", "打贏的卡")
        requireVisible(idQuery("tower-log-button"), "「記修煉」")
        shot("大字戰場")
    }

    func test設定頁關掉之後分頁列換回週報() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openTab("設定")
        let toggle = scrollToPlace(idQuery("settings-tower"), "「妖怪廚房」開關")
        XCTAssertEqual(switchValue(toggle), "1", "「妖怪廚房」預設要是開的")
        tapSwitchKnob(toggle)
        confirmSwitch(toggle, becomes: "0", "「妖怪廚房」")
        shot("設定頁關掉")

        openTab("境界")
        seeStele()
        let isGone = waitUntil(timeout: 5) { !self.element(id: "tab-妖怪廚房").exists }
        XCTAssertTrue(isGone, "遊戲層關掉了，分頁列還有妖怪廚房")
        requireVisible(idQuery("tab-週報"), "分頁列換回的週報")
        XCTAssertFalse(element(id: "realm-weekly-card").exists, "週報在分頁列，境界頁不該重複放")
        scrollToPlace(anyElements(containing: "累計修煉"), "關掉之後還在的「累計修煉」")
        shot("關掉後境界頁")
    }
}
