import XCTest

/// 手動量體組成，從還沒量過的狀態起手：開表單、三欄打數字、看到「算出來會是」的預覽、按「算出境界」，
/// 第一次量測會跳「踏入仙途」的全螢幕慶祝，點一下關掉後境界碑有數字。
/// 身高 174、體重 70、體脂 15%、去脂體重 60 公斤 → FFMI 20.20，體魄 460（第三代），修為 460 是築基後期。
final class MeasureUITests: RencanUITestCase {
    func test手動量體組成踏入仙途() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        shot("還沒量過")
        tapVisibleButton("手動輸入體組成")
        let submit = require(app.buttons["算出境界"], "體組成表單的「算出境界」按鈕")
        seeText("輸入體組成")
        shot("表單打開")
        // App Store 審查 1.4.1：出處要在這張表單上，不用捲就看得到。
        checkSourcesPage(shotName: "出處頁", scrolls: 4)
        seeText("輸入體組成")

        typeNumber("70", into: "weight")
        typeNumber("15", into: "bodyfat")
        typeNumber("60", into: "lean")
        shot("填好三欄")
        let preview = require(element(id: "measurement-preview"), "「算出來會是」的預覽")
        let previewText = preview.label
        XCTAssertTrue(previewText.contains("築基後期"), "預覽不是築基後期：\(previewText)")
        XCTAssertTrue(previewText.contains("FFMI 20.20"), "預覽不是 FFMI 20.20：\(previewText)")
        scrollFormUp()
        shot("預覽築基後期")

        submit.tap()
        passCelebration(heading: "踏入仙途", shotName: "踏入仙途慶祝", sheetButton: submit)
        seeStele()
        // 2026-12-12 境界碑不寫修為總數了（「修為 460」在分析頁的突破紀錄才有）。
        requireVisible(anyElements(containing: "根基穩固・體脂 15.0%"), "境界碑上的根基那一行")
        XCTAssertFalse(app.staticTexts["還沒開始修煉"].exists, "量過了，空狀態還在")
        shot("境界碑有數字")
        // 體組成那一列在境界碑下面，立繪很高，要捲一下才看得到。量過之後右邊還是同一顆「量體組成」。
        scrollAboveTabBar(anyElements(containing: "70.0 公斤・體脂 15.0%"), "體組成列的體重與體脂")
        requireVisible(idQuery("realm-measure"), "體組成列的「量體組成」")
        shot("來源列")
    }

    /// 鍵盤開著的時候預覽可能被擋住，把表單往上推一點再截。
    private func scrollFormUp() {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42))
        let target = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.22))
        from.press(
            forDuration: 0.05, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.3
        )
    }
}

/// 量過不只一次的人（示範資料），表單預覽要寫「體魄看近 3 次的平均」：
/// 今天這筆加上 9 天前、40 天前，三筆都在 90 天內、體脂都在門檻以內。欄位已經帶了上次的數字，不用打。
/// 入口是境界頁體組成那一列右邊的「量體組成」（2026-12-23 介面重排，原本是「手動輸入」）。
final class MeasureAverageUITests: RencanUITestCase {
    func test預覽寫看近三次的平均() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        scrollAboveTabBar(idQuery("realm-measure"), "體組成列的「量體組成」").tap()
        require(app.buttons["算出境界"], "體組成表單的「算出境界」按鈕")
        let preview = require(element(id: "measurement-preview"), "「算出來會是」的預覽")
        let text = preview.label
        XCTAssertTrue(text.contains("體魄看近 3 次的平均"), "預覽沒寫看近三次的平均：\(text)")
        requireVisible(idQuery("measurement-preview"), "畫面上的預覽")
        shot("預覽近三次平均")
    }
}

/// 連點兩下「算出境界」：慶祝照常出現，不會再跳出「蓋掉同一天」的確認（2026-11-25 手感審查）。
final class MeasureDoubleTapUITests: RencanUITestCase {
    func test連點結算只送一次() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        tapVisibleButton("手動輸入體組成")
        let submit = require(app.buttons["算出境界"], "體組成表單的「算出境界」按鈕")
        typeNumber("70", into: "weight")
        typeNumber("15", into: "bodyfat")

        submit.doubleTap()
        passCelebration(heading: "踏入仙途", shotName: "連點結算的慶祝", sheetButton: submit)
        XCTAssertEqual(app.alerts.count + app.sheets.count, 0, "連點兩下「算出境界」跳出了確認")
        seeStele()
    }
}
