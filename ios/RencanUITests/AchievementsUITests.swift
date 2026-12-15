import XCTest

// 成就（2026-12-10）：設定頁最上面的入口卡 → 所有成就 → 點一張拿到的看詳情。
// 從 `-rencanSeed demo` 起手（UITestSupport.demoLifts：九個修煉日、十三筆修煉、三筆量測），
// 只寫死「初入山門」（X01）這一張：條件是記下第一筆修煉，示範資料有修煉就一定拿到，門檻怎麼調都不變。
// 其他張數不寫死，門檻是暫定的，調了會變。
// UI 測試模式下成就的「看過、出過橫幅」只記在記憶體，開 app 時示範資料已經拿到的只記底、不出橫幅，
// 所以這支測試看不到橫幅；看得到「新」。

final class AchievementsUITests: RencanUITestCase {
    func test設定頁入口進所有成就點一張看詳情() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openTab("設定")
        requireVisible(idQuery("achievements-entry"), "設定頁最上面的成就入口卡")
        shot("設定頁成就入口")

        requireVisible(idQuery("achievements-all"), "入口卡的「所有成就」").tap()
        let score = requireVisible(idQuery("achievements-score"), "所有成就頁的「已拿到幾張」")
        XCTAssertTrue(score.label.hasPrefix("已拿到"), "張數那行寫的是：\(score.label)")
        shot("所有成就")

        let first = requireVisible(idQuery("achievement-X01"), "「初入山門」那一格")
        XCTAssertTrue(first.label.contains("初入山門"), "那一格唸的是：\(first.label)")
        first.tap()
        let detail = requireVisible(idQuery("achievement-detail"), "成就詳情")
        XCTAssertTrue(detail.label.contains("初入山門"), "詳情唸的是：\(detail.label)")
        XCTAssertTrue(detail.label.contains("拿到"), "拿到的那張詳情沒寫哪天拿到：\(detail.label)")
        shot("成就詳情")

        tapVisibleButton("關閉")
        let detailQuery = idQuery("achievement-detail")
        let isClosed = waitUntil(timeout: 5) { visibleElement(in: detailQuery) == nil }
        XCTAssertTrue(isClosed, "按了「關閉」，詳情沒有收回去")
        requireVisible(idQuery("achievements-score"), "關掉詳情後回到所有成就")
    }
}
