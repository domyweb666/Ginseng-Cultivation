import XCTest

// 妖怪廚房（放置打怪，2026-12-22）：境界頁的入口卡 → 你回來了 → 戰場 → 升招式清單 → 洞府 → 記修煉，
// 關主戰、打不過的卡、打贏的卡各開一次，再到設定頁把遊戲層關掉。
// UI 測試模式下戰場不走時間（TowerScreen.fight），要看哪一刻用 -rencanTower 指定（UITestSupport）：
// hit 停在第一劍打中的那一格、skill 停在一門功法打中的那一格、away 離開九小時、boss 關主戰打到一半、lost 關主剛跑掉、won 剛打贏。停在哪一層照示範資料的戰力算，
// 這裡不寫死區名與數字。

final class TowerUITests: RencanUITestCase {
    private func openTower(_ scene: String, extra: [String] = []) {
        launch(["-rencanSeed", "demo", "-rencanTower", scene] + extra)
        seeStele(timeout: 30)
        scrollToPlace(idQuery("realm-tower-card"), "境界頁的妖怪廚房入口卡").tap()
    }

    private func waitGone(_ identifier: String, _ what: String) {
        let query = idQuery(identifier)
        let isGone = waitUntil(timeout: 8) { self.visibleElement(in: query) == nil }
        XCTAssertTrue(isGone, "\(what)沒有收掉")
    }

    func test入口卡看離線成果進戰場升招式洞府記修煉() {
        launch(["-rencanSeed", "demo", "-rencanTower", "away"])
        seeStele(timeout: 30)
        let card = scrollToPlace(idQuery("realm-tower-card"), "境界頁的妖怪廚房入口卡")
        let hasReturn = waitUntil(timeout: 10) { card.label.contains("你不在的時候打倒") }
        XCTAssertTrue(hasReturn, "入口卡沒寫離線成果：\(card.label)")
        XCTAssertTrue(card.label.contains("每秒打掉"), "入口卡沒寫每秒打掉多少：\(card.label)")
        shot("入口卡")

        card.tap()
        let title = requireVisible(idQuery("tower-card-title"), "「你回來了」", timeout: 20)
        XCTAssertEqual(title.label, "你回來了")
        requireVisible(anyElements(containing: "離開 9 小時"), "離開多久那一行")
        requireVisible(anyElements(containing: "最多幫你算"), "離線上限那一行")
        shot("你回來了")
        requireVisible(idQuery("tower-card-close"), "「收下」").tap()
        waitGone("tower-card-title", "「你回來了」")

        checkField()
        checkList()
        checkShop()

        requireVisible(idQuery("tower-log-button"), "「記修煉」").tap()
        requireVisible(anyElements(containing: "記下"), "記一筆的表單", timeout: 20)
        tapVisibleButton("取消")
        seeStele()
    }

    /// 戰場：打到哪、眼前這一隻、血量、每秒打掉多少；點妖怪血會少。
    private func checkField() {
        let place = requireVisible(idQuery("tower-place"), "打到哪一層")
        XCTAssertTrue(place.label.contains("層"), "打到哪一層寫的是：\(place.label)")
        requireVisible(idQuery("tower-per-second"), "「每秒打掉」")
        shot("戰場")
        let health = requireVisible(idQuery("tower-health"), "血條")
        let before = health.label
        for _ in 0..<3 {
            requireVisible(idQuery("tower-monster"), "妖怪").tap()
        }
        let isHurt = waitUntil(timeout: 5) { health.label != before }
        XCTAssertTrue(isHurt, "點了妖怪，血沒有少：\(before)")
    }

    /// 升招式清單：靈石夠的那一招升一級，等級真的加一。
    private func checkList() {
        requireVisible(idQuery("tower-list-button"), "「升招式」").tap()
        requireVisible(idQuery("tower-list-title"), "清單的標題")
        let upgrade = requireVisible(idQuery("tower-upgrade-推"), "推那一排的升級鈕")
        let before = upgrade.label
        XCTAssertTrue(upgrade.isEnabled, "靈石該夠升推那一招：\(before)")
        upgrade.tap()
        let isUpgraded = waitUntil(timeout: 5) { upgrade.label != before }
        XCTAssertTrue(isUpgraded, "按了升級，等級沒有變：\(before)")
        requireVisible(anyElements(containing: "會放推山掌"), "這一排會放哪幾招")
        requireVisible(idQuery("tower-upgrade-居家"), "沒練過的居家那一排")
        shot("升招式清單")
        requireVisible(idQuery("tower-list-close"), "「收起」").tap()
        waitGone("tower-list-title", "升招式清單")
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

    func test關主戰打到一半() {
        openTower("boss")
        let target = requireVisible(idQuery("tower-target"), "關主的名字", timeout: 20)
        XCTAssertTrue(target.label.contains("限時 30 秒"), "關主那一行寫的是：\(target.label)")
        shot("關主戰")
        requireVisible(idQuery("tower-back"), "返回鈕").tap()
        seeStele()
    }

    func test打不過的卡收掉之後可以再打一次關主() {
        openTower("lost")
        let title = requireVisible(idQuery("tower-card-title"), "打不過的卡", timeout: 20)
        XCTAssertTrue(title.label.contains("跑掉了"), "卡的標題寫的是：\(title.label)")
        requireVisible(anyElements(containing: "戰力再多"), "還差多少戰力")
        requireVisible(anyElements(containing: "最快的一步"), "最接近升階的那一門")
        shot("打不過的卡")
        requireVisible(idQuery("tower-card-close"), "「先回去打小怪」").tap()
        waitGone("tower-card-title", "打不過的卡")
        let retry = requireVisible(idQuery("tower-retry-boss"), "「再打一次關主」")
        shot("輸過之後的戰場")
        retry.tap()
        requireVisible(idQuery("tower-boss-sign"), "關主登場的木牌")
        shot("關主登場")
    }

    func test打贏的卡() {
        openTower("won")
        let title = requireVisible(idQuery("tower-card-title"), "打贏的卡", timeout: 20)
        XCTAssertTrue(title.label.contains("打贏"), "卡的標題寫的是：\(title.label)")
        shot("打贏的卡")
    }

    /// 六境各開一次，畫面停在第一劍打中的那一格。
    func test六境的攻擊動畫停在打中那一格() {
        for (index, realm) in ["築基", "金丹", "元嬰", "化神", "渡劫", "飛升"].enumerated() {
            launch(["-rencanSeed", "realm\(index)", "-rencanTower", "hit"])
            seeStele(timeout: 30)
            scrollToPlace(idQuery("realm-tower-card"), "境界頁的妖怪廚房入口卡").tap()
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
        let skill = requireVisible(idQuery("tower-skill-腿"), "腿那一招").frame
        let health = requireVisible(idQuery("tower-health"), "血條").frame
        XCTAssertLessThanOrEqual(monster.maxY, skill.minY, "妖怪跟四招疊在一起")
        XCTAssertGreaterThanOrEqual(monster.minY, health.maxY, "妖怪跟血條疊在一起")
        requireVisible(idQuery("tower-list-button"), "「升招式」").tap()
        requireVisible(idQuery("tower-list-title"), "清單的標題")
        shot("小螢幕升招式清單")
    }

    func test字體放到最大戰場不破版() {
        let size = "UICTContentSizeCategoryAccessibilityXXXL"
        openTower("lost", extra: ["-UIPreferredContentSizeCategoryName", size])
        requireVisible(idQuery("tower-card-title"), "打不過的卡", timeout: 20)
        shot("大字打不過的卡")
        scrollToSee(idQuery("tower-card-close"), "「先回去打小怪」").tap()
        waitGone("tower-card-title", "打不過的卡")
        shot("大字戰場")
        requireVisible(idQuery("tower-list-button"), "「升招式」").tap()
        requireVisible(idQuery("tower-list-title"), "清單的標題")
        shot("大字升招式清單")
    }

    func test設定頁關掉之後境界頁沒有入口卡() {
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
        let isGone = waitUntil(timeout: 5) { !self.element(id: "realm-tower-card").exists }
        XCTAssertTrue(isGone, "遊戲層關掉了，境界頁還有入口卡")
        scrollToPlace(anyElements(containing: "累計修煉"), "關掉之後還在的「累計修煉」")
        shot("關掉後境界頁")
    }

    func test帶關掉的參數開起來境界頁沒有入口卡() {
        launch(["-rencanSeed", "demo", "-rencanTower", "off"])
        seeStele(timeout: 30)
        XCTAssertFalse(element(id: "realm-tower-card").exists, "遊戲層關著，境界頁不該有入口卡")
    }
}
