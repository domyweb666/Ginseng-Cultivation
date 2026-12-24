import XCTest

/// 記一筆修煉（核心動作），從只填了身高性別、還沒量過體重的狀態起手：
/// 開表單、選功法、用加減鈕調數字、記下、「引氣入體」的全螢幕慶祝、「今天的修煉」多一行。
/// 記了這一筆就有境界（築基初期），境界頁從空狀態換成境界碑；還沒量過，碑下面那一列寫「還沒量過體組成」，
/// 右邊一顆「量體組成」。
/// 2026-12-23 介面重排：今天的修煉清單不在境界頁上了，境界頁多一張「今天」卡（沒東西時整張不放），
/// 清單從卡片第三列「今天練了幾門」彈出來。
/// 沒量過體重時預覽那格是一句說明；有體重的即時預覽在 LogPreviewUITests。
final class LogUITests: RencanUITestCase {
    func test記一筆後今天的修煉多一行() {
        launch(["-rencanSeed", "profile"] + Self.gameOff)
        seeText("還沒開始修煉", timeout: 30)
        XCTAssertFalse(element(id: "today-card").exists, "沒記過、土裡也沒東西，不該有「今天」卡")
        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        shot("表單打開")

        // 重量從 20 加兩次到 25 公斤，次數從 5 加到 6。功法分頁一開始停在腿，拔山式在拉那頁
        tapButton("拉")
        tapButton("拔山式・硬舉")
        tapButton("重量加 2.5 公斤")
        tapButton("重量加 2.5 公斤")
        tapButton("次數加一")
        waitForText("次數 6")
        waitForText("組數 3")
        require(textContaining("還沒量過體重"), "沒量過體重時預覽那格的說明")
        shot("選拔山式25公斤6下")

        XCTAssertFalse(element(id: "lift-last").exists, "這門從沒記過，不該有「上次」那行")
        submit.tap()
        let line = "量過體重才算得出等級"
        require(anyElements(containing: line).firstMatch, "慶祝上的「\(line)」", timeout: 8)
        passCelebration(heading: "引氣入體", shotName: "引氣入體慶祝", sheetButton: submit)
        let isClosed = waitUntil(timeout: 5) { !submit.exists }
        XCTAssertTrue(isClosed, "按了「記下」，表單沒有收回去")
        requireVisible(anyElements(containing: "築基期人蔘立繪"), "記了第一筆之後的境界碑")
        XCTAssertFalse(app.staticTexts["還沒開始修煉"].exists, "記了一筆，空狀態還在")
        shot("記下之後")

        // 只記了修煉、沒量過：體組成那一列照樣在，右邊是「量體組成」
        scrollAboveTabBar(idQuery("realm-measure"), "體組成列的「量體組成」")
        let info = requireVisible(idQuery("source-info"), "體組成那一列左邊的字")
        XCTAssertTrue(info.label.contains("還沒量過體組成"), "沒量過時那一列寫的是：\(info.label)")

        // 「今天」卡：這一筆給的三發大招、今天練了一門
        scrollAboveTabBar(idQuery("today-lifts"), "記了一筆之後「今天」卡最下面那一列")
        require(element(id: "today-card"), "「今天」卡")
        let charges = requireVisible(idQuery("today-charges"), "「今天」卡的大招那一列")
        XCTAssertTrue(charges.label.contains("還有 3 發大招"), "大招那一列寫的是：\(charges.label)")
        let lifts = requireVisible(idQuery("today-lifts"), "「今天」卡的今天練了幾門")
        XCTAssertTrue(lifts.label.contains("今天練了 1 門"), "那一列寫的是：\(lifts.label)")
        XCTAssertTrue(lifts.label.contains("拔山式"), "那一列沒寫練了哪一門：\(lifts.label)")
        XCTAssertFalse(element(id: "today-ripe").exists, "今天才種下，不該有可以拔的那一列")
        shot("今天卡")

        openTodayLifts()
        requireVisible(anyElements(containing: "25 公斤 × 6 下 × 3 組"), "今天的修煉裡剛記的那一筆")
        shot("今天的修煉多一行")
        closeTodayLifts()
    }
}

/// 有體重時（示範資料）記一筆：預覽跟著功法與重量即時變，「上次」那行只跟著功法變；
/// 這一筆破了坐馬樁的紀錄：表單上重量卡右上角先出現「新紀錄」（槓鈴跟著彎），記下之後是小提示，
/// 不放全螢幕慶祝（2026-12-20 手感層，原本是「功法精進」的全螢幕），清單多一行。
final class LogPreviewUITests: RencanUITestCase {
    func test有體重時預覽跟著數字變() {
        launch(["-rencanSeed", "demo"] + Self.gameOff)
        seeStele(timeout: 30)
        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        // 表單先帶上次記的那一門（推山掌 62.5 公斤）
        expectPreview("預估 1RM 73 公斤・1.04 倍體重")
        expectLast("上次 今天・62.5 公斤 × 5 下 × 3 組")
        shot("表單帶上次的數字")

        // 分頁停在推山掌的推那頁，坐馬樁要先切到腿
        tapButton("腿")
        tapButton("坐馬樁・深蹲")
        expectPreview("預估 1RM 117 公斤・1.66 倍體重")
        expectLast("上次 今天・100 公斤 × 5 下 × 3 組")
        XCTAssertFalse(element(id: "lift-record").exists, "跟上次一樣重，不該寫「新紀錄」")
        shot("換成坐馬樁100公斤")

        tapButton("重量加 2.5 公斤")
        expectPreview("預估 1RM 120 公斤・1.70 倍體重")
        expectLast("上次 今天・100 公斤 × 5 下 × 3 組")
        require(element(id: "lift-record"), "破紀錄時重量卡右上角的「新紀錄」")
        shot("加到102點5公斤預覽跟著變")

        submit.tap()
        passRecordToast(shotName: "破紀錄的小提示", sheetButton: submit)
        openTodayLifts()
        let rows = anyElements(containing: "102.5 公斤 × 5 下 × 3 組")
        requireVisible(rows, "今天的修煉裡剛記的 102.5 公斤那一筆")
        shot("今天的修煉三筆")
    }

    /// 功法格下面的「上次」那行是這段字。
    private func expectLast(_ text: String) {
        let last = require(element(id: "lift-last"), "功法格下面的「上次」那行")
        let isShown = waitUntil(timeout: 5) { last.label == text }
        XCTAssertTrue(isShown, "「上次」那行不是「\(text)」，現在是：\(last.label)")
    }

    /// 等預覽那格出現這段字。沒等到就把它現在寫的字印在失敗訊息裡。
    private func expectPreview(_ text: String) {
        let preview = require(element(id: "lift-preview"), "記一筆表單的即時預覽")
        let isShown = waitUntil(timeout: 5) { preview.label.contains(text) }
        XCTAssertTrue(isShown, "預覽沒有變成「\(text)」，現在是：\(preview.label)")
    }
}

/// 回來還沒記、再記一筆（2026-11-25）：`-rencanSeed away` 是示範資料，修煉全部往前推 40 天。
/// 境界碑上宗門那一行寫「9 天修煉都還在」（2026-12-23 從頁面頂列收進境界碑）；最近沒練、土裡沒東西、
/// 沒有大招，境界頁沒有「今天」卡；天數搬到分析頁「修煉天數」那一層，不放「本週 0 天」。
/// 照上次的數字記一筆就是「出關」。
/// 這一筆多 10 點道行，離下一期還遠，不會變成境界突破；9 天、金丹是外門弟子，下一步是升內門。
final class AwayUITests: RencanUITestCase {
    func test隔40天回來記一筆是出關() {
        launch(["-rencanSeed", "away"] + Self.gameOff)
        seeStele(timeout: 30)
        let stillHere = "9 天修煉都還在"
        let sect = requireVisible(idQuery("realm-sect"), "境界碑上的宗門身分")
        XCTAssertTrue(sect.label.contains(stillHere), "境界碑上的宗門身分是：\(sect.label)")
        XCTAssertFalse(element(id: "today-card").exists, "最近沒練、沒大招，不該有「今天」卡")
        shot("第一屏-天數都還在")
        openAnalysisDetail("analysis-card-days")
        requireVisible(anyElements(containing: "累計修煉"), "修煉天數那一層的累計")
        XCTAssertNil(visibleElement(in: anyElements(containing: "本週")), "這週 0 天，還放著「本週」")
        shot("修煉天數-回來還沒記")
        openTab("境界")
        seeStele()

        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        let last = require(element(id: "lift-last"), "功法格下面的「上次」那行")
        XCTAssertTrue(
            last.label.hasSuffix(" 日・62.5 公斤 × 5 下 × 3 組"), "「上次」那行是：\(last.label)"
        )
        shot("表單-上次寫日期")
        submit.tap()
        require(anyElements(containing: "累計修煉 10 天").firstMatch, "慶祝上的累計天數", timeout: 8)
        passCelebration(heading: "出關", shotName: "出關慶祝", sheetButton: submit)
        let next = requireVisible(idQuery("realm-sect"), "記完之後境界碑上的宗門身分").label
        XCTAssertTrue(next.contains("升內門弟子"), "記完之後宗門那一行沒換回下一步：\(next)")
        openTodayLifts()
        requireVisible(
            anyElements(containing: "62.5 公斤 × 5 下 × 3 組"), "今天的修煉裡剛記的那一筆"
        )
        shot("出關之後今天的修煉")
        closeTodayLifts()
        openAnalysisDetail("analysis-card-days")
        requireVisible(anyElements(containing: "本週"), "記了一筆之後回來的「本週」")
        shot("出關之後的修煉天數")
    }
}

/// 加減鈕按住會一直走（2026-11-25 手感審查 #2）。震動與「會不會快到停不住」只有真機驗得到。
final class LogHoldUITests: RencanUITestCase {
    func test加減鈕按住連續走() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        tapVisibleButton("記一筆修煉")
        require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        waitForText("次數 5")

        app.buttons["次數加一"].press(forDuration: 1.5)
        let reps = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "次數 "))
        let count = Int(reps.firstMatch.label.dropFirst(3)) ?? 0
        XCTAssertGreaterThan(count, 6, "按住「次數加一」1.5 秒，次數只到 \(count)")

        app.buttons["重量加 2.5 公斤"].press(forDuration: 2)
        shot("按住次數1點5秒重量2秒")
    }
}

/// 連點兩下「記下」：只存一筆（2026-11-25 手感審查）。這一筆破紀錄，2026-12-20 起是小提示不是全螢幕慶祝。
final class LogDoubleTapUITests: RencanUITestCase {
    func test連點記下只存一筆() {
        launch(["-rencanSeed", "demo"] + Self.gameOff)
        seeStele(timeout: 30)
        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        tapButton("腿")
        tapButton("坐馬樁・深蹲")
        tapButton("重量加 2.5 公斤")

        submit.doubleTap()
        passRecordToast(shotName: "連點記下的小提示", sheetButton: submit)
        let detail = "102.5 公斤 × 5 下 × 3 組"
        openTodayLifts()
        requireVisible(anyElements(containing: detail), "今天的修煉裡剛記的那一筆")
        shot("連點記下之後")
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", detail))
        XCTAssertEqual(rows.count, 1, "連點兩下「記下」，存成 \(rows.count) 筆")
    }
}

/// 第四排「居家」（2026-12-12）：分頁多一個「居家」，七門在家不用器材的功法。
/// 居家沒有重量那格；棒式的「次數」換成「秒數」，一次加減 5 秒。
/// 示範資料有體重：預覽講「這一組幾下」「再做幾下升某階」，不講 1RM。
final class LogHomeUITests: RencanUITestCase {
    func test居家那排沒有重量棒式記秒數() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        tapVisibleButton("記一筆修煉")
        require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        tapButton("居家")
        require(app.buttons["鐵板橋・棒式"], "居家那排的鐵板橋")
        shot("居家那排七門")

        tapButton("伏虎式・伏地挺身")
        waitForText("次數 5")
        XCTAssertFalse(app.buttons["重量加 2.5 公斤"].exists, "居家功法不該有重量那格")
        expectPreview("這一組 5 下")
        expectPreview("再做")
        shot("伏虎式5下的預覽")

        tapButton("鐵板橋・棒式")
        waitForText("秒數 30")
        tapButton("秒數加 5")
        waitForText("秒數 35")
        expectPreview("這一次撐 35 秒")
        shot("鐵板橋撐35秒")
    }

    /// 從只填了身高性別起手，記一筆伏地挺身：慶祝是引氣入體，清單那一列寫「6 下 × 3 組」，
    /// 分析頁功法那一層的雷達圖預設看剛練的居家那一張（伏虎式在上面）、伏虎式那張卡攤開。
    func test記一筆伏地挺身功法頁多一張伏虎式() {
        launch(["-rencanSeed", "profile"] + Self.gameOff)
        seeText("還沒開始修煉", timeout: 30)
        tapVisibleButton("記一筆修煉")
        let submit = require(app.buttons["記下"], "記一筆表單的「記下」按鈕")
        tapButton("居家")
        tapButton("伏虎式・伏地挺身")
        tapButton("次數加一")
        waitForText("次數 6")
        submit.tap()
        passCelebration(heading: "引氣入體", shotName: "伏地挺身引氣入體", sheetButton: submit)
        openTodayLifts()
        requireVisible(anyElements(containing: "6 下 × 3 組"), "今天的修煉裡剛記的伏地挺身")
        shot("今天的修煉有伏虎式")
        closeTodayLifts()

        openAnalysisDetail("analysis-card-gong")
        seeText("功法雷達")
        let radar = require(element(id: "gong-radar"), "功法雷達")
        XCTAssertTrue(radar.label.contains("伏虎式"), "雷達沒有預設看居家那一張：\(radar.label)")
        shot("功法頁雷達居家一排")
        scrollToSee(idQuery("move-card-pushUp"), "伏虎式的功法卡")
        shot("功法頁伏虎式卡")
    }

    /// 等預覽那格出現這段字。
    private func expectPreview(_ text: String) {
        let preview = require(element(id: "lift-preview"), "記一筆表單的即時預覽")
        let isShown = waitUntil(timeout: 5) { preview.label.contains(text) }
        XCTAssertTrue(isShown, "預覽沒有寫「\(text)」，現在是：\(preview.label)")
    }
}
