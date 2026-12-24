import XCTest

// `-rencanSeed demo`：身高 174、男，三筆量測（最新 70.4 公斤、體脂 14.2%）、
// 九天十三筆修煉（今天兩筆：坐馬樁 100 公斤、推山掌 62.5 公斤）。
// 修為約 2100（道行 90、功法 1250、體魄近 800），金丹後期；修煉 9 天，宗門身分是外門弟子。
// 斷言不寫死修為的數字（那是規則引擎算的），認境界、期別與體脂那一句。
// 最近七天練了四天（6、4、2 天前與今天）：土裡有三隻可以拔、十五發大招、今天練了兩門，
// 境界頁「今天」卡三列都在（2026-12-23 介面重排）。
// 一個流程一個類別：截圖檔名的流水號是每個測試各自從 01 起算，分開才不會撞名。

extension RencanUITestCase {
    /// 點分頁列的「分析」到分析頁。
    func openAnalysis() {
        openTab("分析")
    }
}

/// 境界頁（境界碑、體組成列、「今天」卡），加上分析頁境界那一層從頭捲到尾：
/// 宗門卡、FFMI 變化、突破紀錄、天梯、境界怎麼算。
final class DemoRealmUITests: RencanUITestCase {
    func test示範資料境界頁與分析境界那一層() {
        launch(["-rencanSeed", "demo"])
        checkPortraitFillsTop(seeStele(timeout: 30))
        requireVisible(anyElements(containing: "根基穩固・體脂 14.2%"), "境界碑上修為與根基那一行")
        let sect = requireVisible(idQuery("realm-sect"), "境界碑上的宗門身分")
        XCTAssertTrue(sect.label.contains("外門弟子"), "宗門那一行唸的是：\(sect.label)")
        requireVisible(idQuery("share-card-open"), "浮在立繪右上角的分享鍵")
        shot("境界頁")
        scrollAboveTabBar(idQuery("today-lifts"), "「今天」卡最下面那一列")
        require(element(id: "today-card"), "「今天」卡")
        shot("境界頁-今天卡")
        openTodayLifts()
        require(element(id: "today-list"), "今天的修煉表單裡的清單")
        requireVisible(anyElements(containing: "100 公斤 × 5 下 × 3 組"), "今天的坐馬樁那一筆")
        shot("境界頁-今天的修煉")
        closeTodayLifts()

        openAnalysisDetail("analysis-card-realm")
        shot("分析境界-頂")
        scrollShots("分析境界", count: 3)
        checkRealmSection()

        let rules = app.buttons.matching(named("境界怎麼算"))
        scrollToSee(rules, "「境界怎麼算」那一列").tap()
        require(textContaining("體脂計不太準"), "點開「境界怎麼算」後的說明")
        scrollDown()
        shot("分析境界-境界怎麼算點開")
        checkSourcesPage(shotName: "境界怎麼算-出處頁")
    }

    /// 「今天」卡三列：可以拔的點了到園子、大招點了進戰場（返回回境界頁）、今天練了幾門在上一支點過。
    func test今天卡三列與去園子打關主() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        scrollAboveTabBar(idQuery("today-lifts"), "「今天」卡最下面那一列")
        let ripe = requireVisible(idQuery("today-ripe"), "可以拔的那一列")
        XCTAssertTrue(ripe.label.contains("土裡有 3 隻可以拔"), "那一列寫的是：\(ripe.label)")
        let charges = requireVisible(idQuery("today-charges"), "大招那一列")
        XCTAssertTrue(charges.label.contains("還有 15 發大招"), "那一列寫的是：\(charges.label)")
        let lifts = requireVisible(idQuery("today-lifts"), "今天練了幾門那一列")
        XCTAssertTrue(lifts.label.contains("今天練了 2 門"), "那一列寫的是：\(lifts.label)")
        XCTAssertLessThanOrEqual(ripe.frame.maxY, charges.frame.minY, "可以拔的排在大招上面")
        XCTAssertLessThanOrEqual(charges.frame.maxY, lifts.frame.minY, "大招排在今天練了幾門上面")

        charges.tap()
        requireVisible(idQuery("tower-place"), "點大招那一列進的戰場", timeout: 20)
        requireVisible(idQuery("tower-back"), "戰場的返回鈕").tap()

        requireVisible(idQuery("today-ripe"), "戰場返回後境界頁上可以拔的那一列", timeout: 20).tap()
        requireVisible(idQuery("garden-title"), "點了去拔之後的園子", timeout: 20)
        let tab = requireVisible(idQuery("tab-garden"), "分頁列的園子")
        XCTAssertTrue(waitUntil(timeout: 5) { tab.isSelected }, "去了園子，分頁列選中的不是園子")
        requireVisible(idQuery("garden-pull"), "園子裡可以拔的土堆", timeout: 20)
        shot("今天卡去拔到園子")
        openTab("境界")
        requireVisible(idQuery("today-ripe"), "從園子回來的境界頁")
    }

    /// 立繪貼齊螢幕左右邊、上緣在螢幕頂，整張 4:5 沒有裁（2026-12-24 多米選的排法 C）。
    private func checkPortraitFillsTop(_ portrait: XCUIElement) {
        let frame = portrait.frame
        let screen = app.frame
        XCTAssertEqual(frame.minX, screen.minX, accuracy: 1, "立繪左邊沒有貼齊螢幕")
        XCTAssertEqual(frame.maxX, screen.maxX, accuracy: 1, "立繪右邊沒有貼齊螢幕")
        XCTAssertEqual(frame.minY, screen.minY, accuracy: 1, "立繪上緣沒有伸到螢幕頂")
        XCTAssertEqual(frame.height, frame.width * 5 / 4, accuracy: 1, "立繪不是整張 4:5")
    }

    /// 修煉卡頁。2026-11-21 多米看存下來的圖，外框上下比左右窄；這裡留一張圖，在檢查線的截圖裡看四邊是不是一樣寬。
    func test修煉卡頁() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        let open = app.buttons.matching(identifier: "share-card-open")
        requireVisible(open, "立繪右上角的分享鍵").tap()
        requireVisible(app.buttons.matching(identifier: "share-card-save"), "修煉卡頁的「存到相簿」")
        shot("修煉卡頁")
        // 打一個道號，看卡上只有名字、沒有「道號」那行小字（2026-11-21 多米選的）
        let field = requireVisible(
            app.textFields.matching(identifier: "share-card-dao-name"), "道號那一欄"
        )
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        // 打完按「完成」收鍵盤再截圖：鍵盤開著時卡片被推到頁首底下，卡上的道號拍不到（第一版截圖就是這樣）
        field.typeText("Domy\n")
        _ = waitUntil(timeout: 3) { !app.keyboards.firstMatch.exists }
        shot("修煉卡頁-打了道號")
        typeOverLimitEnglish(into: field)
        shot("修煉卡頁-英文超過八個字")
        typeFullDaoName(into: field)
        XCTAssertFalse(
            app.staticTexts["share-card-dao-name-limit"].exists, "剛好八個字，不該出現字數提醒"
        )
        shot("修煉卡頁-道號八個字")
        typeOneMoreDaoNameCharacter(into: field)
        shot("修煉卡頁-道號超過八個字")
    }

    /// 已經八個字再多打一個：多的那個字不能留在欄位裡，欄位下面要出現「道號最多 8 個字」（2026-11-21 多米要的）。
    private func typeOneMoreDaoNameCharacter(into field: XCUIElement) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText("仙\n")
        _ = waitUntil(timeout: 3) { !app.keyboards.firstMatch.exists }
        let hint = requireVisible(
            app.staticTexts.matching(identifier: "share-card-dao-name-limit"), "道號超過八個字的提醒"
        )
        XCTAssertEqual((field.value as? String)?.count, 8, "道號超過八個字，多的字沒有被拿掉")
        // 注音選字中不截字，靠的是接到輸入框本體去問它；這裡驗有接到（選字本身模擬器測不到，要真機）
        XCTAssertEqual(hint.value as? String, "有接到輸入框", "沒接到道號輸入框，選字中不截字不會有作用")
    }

    /// 英文也是最多八個字（2026-11-22 多米要的）：一次打九個英文字，多的字不能留在欄位裡，欄位下面要出現提醒。
    /// 不能靠「原本的 Domy 加五個字」湊超過：點欄位時 Domy 可能整個被選起來，打字就把它蓋掉
    /// （檢查線 run 45010989267 就是這樣，欄位只剩五個字）。九個字不管有沒有蓋掉都會超過。
    private func typeOverLimitEnglish(into field: XCUIElement) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText("Abcdefghi\n")
        _ = waitUntil(timeout: 3) { !app.keyboards.firstMatch.exists }
        requireVisible(
            app.staticTexts.matching(identifier: "share-card-dao-name-limit"), "英文超過八個字的提醒"
        )
        XCTAssertEqual((field.value as? String)?.count, 8, "英文道號超過八個字，多的字沒有被拿掉")
    }

    /// 道號打滿八個字：卡上名字那一格會縮字，留一張圖看有沒有被截掉、擠到右邊的境界。
    /// 欄位的字靠右，點右緣游標會在字尾，刪掉原本八個英文字再打八個中文字（最寬的情況）。
    /// 這裡不檢查打進去的字：游標萬一沒在字尾，結果會夾著英文，但一樣是八個字，看截圖就知道。
    private func typeFullDaoName(into field: XCUIElement) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8))
        field.typeText("太虛逍遙無極真人\n")
        _ = waitUntil(timeout: 3) { !app.keyboards.firstMatch.exists }
    }

    /// 境界那一層四塊都在。這一層不是懶載入，捲到哪裡都找得到，所以放在截完圖之後才查。
    private func checkRealmSection() {
        require(textContaining("再修煉 15 天，升內門弟子"), "宗門卡的下一步")
        waitForText("FFMI 變化")
        waitForText("突破紀錄")
        require(anyElements(containing: "・開始修煉").firstMatch, "突破紀錄的第一筆")
        waitForText("天梯")
        require(anyElements(containing: "你在這裡・後期").firstMatch, "天梯上「你在這裡」那一列")
    }
}

/// 分析頁功法那一層：功法雷達、三格統計、練過的四張功法卡、沒練過的收合卡、點一張進單一功法頁、
/// 功法等級怎麼算。修煉天數那一層：兩格天數、最近修煉先列 5 筆（2026-12-23 從功法段搬來）。
final class DemoGongUITests: RencanUITestCase {
    func test示範資料功法那一層與單一功法頁() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openAnalysisDetail("analysis-card-gong")
        seeText("功法雷達")
        // 進這一層第一屏就看得到整張雷達，不被分頁列蓋到。
        let radar = requireVisible(idQuery("gong-radar"), "第一屏的功法雷達")
        XCTAssertLessThan(radar.frame.maxY, tabBarTop, "第一屏的雷達圖下緣被分頁列蓋到")
        shot("功法-頂")
        scrollDown()
        seeText("十九門功法")
        shot("功法-往下捲")

        openMoveDetail()
        expandUntrained()
        // 最近修煉搬去修煉天數那一層了
        XCTAssertFalse(app.staticTexts["最近修煉"].exists, "功法那一層還放著「最近修煉」")
        scrollShots("功法", count: 2)

        let rules = app.buttons.matching(named("功法等級怎麼算"))
        scrollToSee(rules, "「功法等級怎麼算」那一列").tap()
        require(textContaining("用你那組的重量和次數"), "點開「功法等級怎麼算」後的說明")
        scrollDown()
        shot("功法-等級怎麼算點開")
        checkSourcesPage(shotName: "功法怎麼算-出處頁")
    }

    func test示範資料修煉天數那一層() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openAnalysisDetail("analysis-card-days")
        seeText("修煉天數")
        requireVisible(anyElements(containing: "一共修煉"), "兩格天數裡的累計")
        requireVisible(anyElements(containing: "本週"), "今天有練，兩格天數裡的本週")
        require(app.staticTexts["最近修煉"], "「最近修煉」的標題")
        XCTAssertFalse(element(id: "gong-empty").exists, "有修煉紀錄，卻顯示「還沒有修煉紀錄」")
        shot("修煉天數-頂")
        showAllRecent()
    }

    /// 點拔山式那張卡（120 公斤 × 5 下 → 大概最重 140 公斤），看單一功法頁，再按「關閉」回來。
    /// 改版 A 只攤開練過的四門（坐馬樁、推山掌、拔山式、攀雲梯），拔山式是第三張。
    private func openMoveDetail() {
        let card = scrollAboveTabBar(idQuery("move-card-dead"), "拔山式的功法卡")
        let cardText = card.label
        XCTAssertTrue(cardText.contains("大概最重 140 公斤"), "拔山式卡不是大概最重 140 公斤：\(cardText)")
        card.tap()
        seeText("拔山式・硬舉")
        let records = require(app.staticTexts["全部紀錄"].firstMatch, "單一功法頁的「全部紀錄」")
        require(textContaining("共 2 筆，從 128 公斤到 140 公斤"), "走勢圖底下那句話")
        shot("單一功法頁-拔山式")
        tapButton("關閉")
        let isClosed = waitUntil(timeout: 5) { !records.exists }
        XCTAssertTrue(isClosed, "按了「關閉」，單一功法頁沒有收回去")
    }

    /// 沒練過的十五門收成一張卡，名字寫在卡上；點了原地展開，看得到抱鼎樁那一格。
    private func expandUntrained() {
        let toggle = scrollAboveTabBar(idQuery("gong-untrained"), "「還沒練過的 15 門」那張卡")
        XCTAssertTrue(toggle.label.contains("抱鼎樁"), "收合卡上沒寫抱鼎樁：\(toggle.label)")
        toggle.tap()
        require(element(id: "move-card-frontSquat"), "展開後抱鼎樁那一格")
        shot("功法-沒練過的展開")
    }

    /// 最近修煉先列 5 筆，第 6 列「顯示全部 13 筆」點了才把其他幾筆列出來。
    private func showAllRecent() {
        let button = scrollAboveTabBar(idQuery("recent-show-all"), "「顯示全部」那一列")
        XCTAssertEqual(button.label, "顯示全部 13 筆", "最近修煉第 6 列的字不對")
        button.tap()
        let isGone = waitUntil(timeout: 5) { !button.exists }
        XCTAssertTrue(isGone, "點了「顯示全部」，那一列還在")
        shot("修煉天數-最近修煉顯示全部")
    }
}

/// 設定頁（這一版只有「身體」區）：看得到身高 174，加減鈕改得動。
final class DemoSettingsUITests: RencanUITestCase {
    func test示範資料設定頁() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openTab("設定")
        seeText("身體")
        requireVisible(anyElements(containing: "174"), "身高 174")
        shot("設定頁")

        tapVisibleButton("身高加一公分")
        requireVisible(anyElements(containing: "175"), "加一公分後的身高 175")
        shot("設定頁-身高175")
        tapVisibleButton("身高減一公分")
        requireVisible(anyElements(containing: "174"), "減回來的身高 174")
        holdHeightPlus()

        openTab("境界")
        seeStele()
        requireVisible(anyElements(containing: "根基穩固・體脂 14.2%"), "回境界頁還在的修為與根基那一行")
    }

    /// 身高每走一格都存檔重畫，要確認按住時走得下去，不會停在第一格（2026-11-25 手感審查 #2）。
    /// 走完一格一格按回 174。
    private func holdHeightPlus() {
        app.buttons["身高加一公分"].firstMatch.press(forDuration: 1.5)
        let query = app.descendants(matching: .any).matching(
            NSPredicate(format: "label MATCHES %@", "1[0-9]{2}[^0-9]*公分")
        )
        let text = requireVisible(query, "身高的數字").label
        let height = Int(text.prefix(3)) ?? 0
        shot("設定頁-按住身高加")
        XCTAssertGreaterThan(height, 175, "按住「身高加一公分」1.5 秒，身高只到 \(text)")
        for _ in 174..<max(height, 175) {
            tapVisibleButton("身高減一公分")
        }
        requireVisible(anyElements(containing: "174"), "按回來的身高 174")
    }
}

/// `-rencanSeed realm0` 到 `realm5`：六個境界各塞夠多天的修煉，看深色卡的底色、印章、立繪。
/// `-rencanSeed unstable`：金丹但體脂 24%，看根基不穩那一行與境界碑最下面降體脂的說明
/// （2026-12-23 白卡併進深色卡，那句話跟著進來）。
/// `-rencanSeed gateAfter`：先量到金丹、最新體脂 24%，境界照舊，一樣有那句說明。
final class SteleCardsUITests: RencanUITestCase {
    func test六個境界的深色卡與根基不穩() {
        let realmNames = ["築基", "金丹", "元嬰", "化神", "渡劫", "飛升"]
        for (index, name) in realmNames.enumerated() {
            launch(["-rencanSeed", "realm\(index)"])
            requireVisible(
                anyElements(containing: "\(name)期人蔘精的圖"), "\(name)的立繪", timeout: 60
            )
            shot("深色卡-\(name)")
        }

        launch(["-rencanSeed", "unstable"])
        seeStele(timeout: 30)
        requireVisible(anyElements(containing: "根基不穩・體脂 24.0%"), "根基不穩那一行")
        shot("深色卡-根基不穩")
        scrollToSee(anyElements(containing: "體魄才算進修為"), "境界碑最下面降體脂的那一句")
        shot("根基不穩-降體脂那句")

        launch(["-rencanSeed", "gateAfter"])
        requireVisible(anyElements(containing: "金丹期人蔘精的圖"), "照舊是金丹的立繪", timeout: 30)
        scrollToSee(anyElements(containing: "體魄才算進修為"), "境界碑最下面降體脂的那一句")
        shot("突破過又根基不穩-降體脂那句")
    }
}

/// 境界碑的立繪有沒有在動。測試模式預設不播，這一支另外帶 -rencanPlayPortrait 讓它照播，
/// 隔三秒各拍一次螢幕，兩張要不一樣（2026-12-10 起是循環影片，金丹一輪 4 秒，三秒後一定換了畫面）。
/// 順不順、接縫有沒有跳只有真機看得出來。
final class PortraitMotionUITests: RencanUITestCase {
    func test境界碑的立繪隔三秒換了格() {
        launch(["-rencanSeed", "demo", "-rencanPlayPortrait"])
        // 只確認它在，不問點不點得到：播影片時立繪關掉了觸控。
        require(
            anyElements(containing: "金丹期人蔘精的圖").firstMatch, "境界碑的立繪", timeout: 30
        )
        // 拍整個螢幕來比：只拍立繪那個元素，模擬器會回「畫不出截圖」（2026-11-16 檢查線紅過）。
        // 狀態列的時間在模擬器上是固定的，整頁只有立繪會變。
        let first = XCUIScreen.main.screenshot().pngRepresentation
        shot("動畫-第一張")
        Thread.sleep(forTimeInterval: 3)
        let second = XCUIScreen.main.screenshot().pngRepresentation
        shot("動畫-三秒後")
        XCTAssertNotEqual(first, second, "隔了三秒，畫面一點都沒變，立繪影片沒有在播")
    }
}

/// `-rencanSeed female`：身高 160、女，一筆量測（60 公斤、體脂 23%、去脂 46 公斤）。
/// 看女性 27% 的體脂門檻（體脂 23% 是根基穩固），只有一筆量測時走勢那格的說明。
final class FemaleUITests: RencanUITestCase {
    func test女性版境界頁與分析境界那一層() {
        launch(["-rencanSeed", "female"])
        seeStele(timeout: 30)
        requireVisible(anyElements(containing: "體脂 23.0%"), "境界碑上的體脂 23.0%")
        shot("境界頁")

        openAnalysisDetail("analysis-card-realm")
        waitForText("天梯")
        require(textContaining("目前只量過一次"), "只有一筆量測時走勢那格的說明")
        shot("分析境界-頂")
        scrollShots("分析境界", count: 2)
    }
}
