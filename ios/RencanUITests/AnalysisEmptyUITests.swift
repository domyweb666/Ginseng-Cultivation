import XCTest

// 分析頁（2026-12-23 介面重排）：第一層四張結論卡（功法、境界、修煉天數、成就），點前三張進第二層
// （左上「‹ 分析」返回，識別碼 analysis-back），成就那張直接彈出所有成就。
// 原本的「境界｜功法」分段沒了；最近修煉搬到修煉天數那一層。

/// `-rencanSeed profile`（填了身高性別、沒量過、沒修煉，所以還沒有境界）：第一層四張卡各寫一句空狀態，
/// 境界與修煉天數那兩層各是一張卡、裡面一句話。
final class AnalysisEmptyUITests: RencanUITestCase {
    func test分析頁空狀態四張卡與第二層各有一句話() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 30)
        openAnalysis()
        expectCard("analysis-card-gong", says: "還沒練過任何一門")
        expectCard("analysis-card-realm", says: "還沒有境界")
        expectCard("analysis-card-days", says: "還沒開始修煉")
        expectCard("achievements-entry", says: "還沒拿到成就")
        XCTAssertNil(
            visibleElement(in: idQuery("share-card-open")), "還沒有境界，分析頁不該有分享鍵"
        )
        shot("第一層空狀態")

        openAnalysisDetail("analysis-card-realm")
        let realmNote = anyElements(containing: "這裡就會有突破紀錄和天梯")
        requireVisible(realmNote, "境界那一層空狀態那句話")
        shot("境界空狀態")

        openAnalysisDetail("analysis-card-days")
        let daysNote = scrollToSee(idQuery("gong-empty"), "修煉天數那一層空狀態那句話")
        let noteText = daysNote.label
        XCTAssertTrue(noteText.contains("還沒有修煉紀錄"), "修煉天數空狀態的字不對：\(noteText)")
        XCTAssertNil(
            visibleElement(in: anyElements(containing: "累計修煉")), "一天都沒練過，不該擺 0 天"
        )
        shot("修煉天數空狀態")
    }

    /// 第一層那張卡在畫面上，而且唸得到這句結論。
    private func expectCard(_ identifier: String, says words: String) {
        let card = requireVisible(idQuery(identifier), "分析頁第一層的卡 \(identifier)")
        XCTAssertTrue(card.label.contains(words), "\(identifier) 唸的是：\(card.label)")
    }
}

/// `-rencanSeed demo`：四張卡都在第一屏、各有結論；進出第二層的三條路
/// （卡片進去、左上返回、再點一次分頁列的「分析」）；成就卡點了開所有成就。
final class AnalysisLayersUITests: RencanUITestCase {
    func test四張卡進第二層與回第一層() {
        launch(["-rencanSeed", "demo"])
        seeStele(timeout: 30)
        openAnalysis()
        let gong = idQuery("analysis-card-gong")
        let back = idQuery("analysis-back")
        // 示範資料練過四門（坐馬樁、推山掌、拔山式、攀雲梯）、九天
        let gongCard = requireVisible(gong, "功法卡")
        XCTAssertTrue(gongCard.label.contains("練過 4 門"), "功法卡唸的是：\(gongCard.label)")
        let realmCard = requireVisible(idQuery("analysis-card-realm"), "境界卡")
        XCTAssertTrue(realmCard.label.contains("金丹"), "境界卡唸的是：\(realmCard.label)")
        let daysCard = requireVisible(idQuery("analysis-card-days"), "修煉天數卡")
        XCTAssertTrue(daysCard.label.contains("累計 9 天"), "修煉天數卡唸的是：\(daysCard.label)")
        let entry = requireVisible(idQuery("achievements-entry"), "成就卡")
        XCTAssertLessThanOrEqual(entry.frame.maxY, tabBarTop, "第一屏放不下四張卡")
        requireVisible(idQuery("share-card-open"), "分析頁右上角的分享鍵")
        shot("第一層")

        // 點功法進第二層；左上返回回第一層
        gongCard.tap()
        let backButton = requireVisible(back, "第二層的返回")
        XCTAssertEqual(backButton.label, "回分析")
        seeText("功法雷達")
        expectGone(gong, "進了第二層，第一層的卡還在畫面上")
        shot("功法第二層")
        backButton.tap()
        requireVisible(gong, "按返回之後的第一層")
        expectGone(back, "按了返回，還在第二層")

        // 在第二層再點一次分頁列的「分析」，也回第一層
        requireVisible(idQuery("analysis-card-days"), "修煉天數卡").tap()
        requireVisible(back, "修煉天數那一層的返回")
        seeText("最近修煉")
        requireVisible(anyElements(containing: "累計修煉"), "修煉天數那一層的累計")
        shot("修煉天數第二層")
        openTab("分析")
        requireVisible(gong, "再點一次分頁列「分析」之後的第一層")
        expectGone(back, "再點一次分頁列的「分析」，還在第二層")

        // 成就卡：點了彈出所有成就，關掉回第一層
        requireVisible(idQuery("achievements-entry"), "成就卡").tap()
        let score = requireVisible(idQuery("achievements-score"), "所有成就頁的「已拿到幾張」")
        tapVisibleButton("關閉")
        let isClosed = waitUntil(timeout: 5) { !score.exists }
        XCTAssertTrue(isClosed, "按了「關閉」，所有成就沒有收回去")
        requireVisible(gong, "關掉所有成就之後的第一層")
    }

    private func expectGone(_ query: XCUIElementQuery, _ message: String) {
        let isGone = waitUntil(timeout: 5) { self.visibleElement(in: query) == nil }
        XCTAssertTrue(isGone, message)
    }
}
