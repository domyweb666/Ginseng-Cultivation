import XCTest

// 給多米看的截圖（2026-12-23 介面重排）：境界、園子、分析、功法那一層、設定，每一頁三種：
// 一般尺寸、小螢幕（-rencanTowerSmall，四頁連分頁列框成 375×667）、最大的輔助字級。
// 境界頁另外有深色模式（2026-12-24 立繪改成貼齊螢幕邊、整張不裁，分享鍵浮在立繪上）與空狀態。
// 這一組不驗行為（行為在各頁自己的測試），只把人帶到那一頁、等該在的東西出來就截。
// 檔名不加類別名與流水號，直接是 rework-〈哪一頁〉〈-small／-xxxl〉.png（plainShot），找圖不用猜號碼。
// 只跑這一組：檢查線手動執行時 only 填 RencanUITests/ReworkShotsUITests。
// 資料：
//   四頁用 -rencanSeed demo：金丹後期、量過體組成；最近七天練了四天，境界頁「今天」卡三列都在。
//   園子用 -rencanGarden：8 點可以拔（早上）、3 點還在睡（園子，點土堆是晚上）；
//   空土用 -rencanSeed away：修煉都在 40 天前，土裡沒東西、沒有大招、沒拔過。

final class ReworkShotsUITests: RencanUITestCase {
    /// 同一頁看幾種樣子。深色只有境界頁截：用 app 自己的外觀設定（設定頁「外觀」選深色存的那個值，
    /// VeggieKit 的 Appearance.storageKey），從啟動參數帶進去，不寫進模擬器。
    /// 2026-12-24 試過 XCUIDevice.shared.appearance = .dark，檢查線上截出來還是淺色。
    private enum Variant {
        case regular
        case small
        case xxxl
        case dark

        /// 接在檔名最後面。
        var suffix: String {
            switch self {
            case .regular:
                return ""
            case .small:
                return "-small"
            case .xxxl:
                return "-xxxl"
            case .dark:
                return "-dark"
            }
        }

        var arguments: [String] {
            switch self {
            case .regular:
                return []
            case .dark:
                return ["-appearance", "dark"]
            case .small:
                return ["-rencanTowerSmall"]
            case .xxxl:
                let size = "UICTContentSizeCategoryAccessibilityXXXL"
                return ["-UIPreferredContentSizeCategoryName", size]
            }
        }
    }

    // MARK: 境界、分析、功法、設定

    func test四頁一般尺寸() {
        shootPages(.regular)
    }

    func test四頁小螢幕() {
        shootPages(.small)
    }

    func test四頁最大字級() {
        shootPages(.xxxl)
    }

    /// 深色模式的境界頁。立繪與下面那一塊深淺色長一樣，要看的是浮在立繪上的分享鍵、
    /// 狀態列的字、下面幾張卡與分頁列。
    func test境界頁深色() {
        launch(["-rencanSeed", "demo"] + Variant.dark.arguments)
        seeStele(timeout: 60)
        shootRealm(.dark)
    }

    /// 深色加最大字級，捲到「今天」卡：看狀態列底下墊的那條頁面底色在深色模式的樣子。
    /// 一般字級整頁捲到底，立繪還有半張蓋在狀態列底下，那條不會出來（rework-realm-today、-dark），
    /// 要最大字級才捲得過立繪（rework-realm-today-xxxl 是淺色的）。那條不接觸控、旁白不唸，
    /// 測試查不到它，所以只截圖，靠看圖。
    func test境界頁深色最大字級() {
        launch(["-rencanSeed", "demo"] + Variant.dark.arguments + Variant.xxxl.arguments)
        seeStele(timeout: 60)
        scrollAboveTabBar(idQuery("realm-measure"), "體組成列的「量體組成」")
        scrollAboveTabBar(idQuery("today-lifts"), "「今天」卡最下面那一列")
        plainShot("rework-realm-today-dark-xxxl")
    }

    /// 一筆紀錄都沒有的境界頁：只有空狀態那張卡，沒有分享鍵、體組成列、「今天」卡、週報卡。
    func test境界頁空狀態() {
        launch(["-rencanSeed", "profile"])
        seeText("還沒開始修煉", timeout: 60)
        requireVisible(app.buttons.matching(named("手動輸入體組成")), "空狀態的「手動輸入體組成」")
        plainShot("rework-realm-empty")
    }

    private func shootPages(_ variant: Variant) {
        launch(["-rencanSeed", "demo"] + variant.arguments)
        seeStele(timeout: 60)
        shootRealm(variant)

        openTab("分析")
        let gong = requireVisible(idQuery("analysis-card-gong"), "分析頁第一層的功法卡")
        require(element(id: "achievements-entry"), "分析頁第一層的成就卡")
        plainShot("rework-analysis" + variant.suffix)

        gong.tap()
        requireVisible(idQuery("analysis-back"), "功法那一層的返回")
        seeText("功法雷達")
        plainShot("rework-gong" + variant.suffix)

        openTab("設定")
        seeText("身體")
        plainShot("rework-settings" + variant.suffix)
    }

    /// 境界頁比一屏長，截三張：第一屏（貼到螢幕頂的立繪、浮在右上角的分享鍵、立繪下面那一塊字）、
    /// 體組成那一列、「今天」卡與週報卡。
    private func shootRealm(_ variant: Variant) {
        requireVisible(idQuery("share-card-open"), "浮在立繪右上角的分享鍵")
        require(element(id: "realm-sect"), "境界碑上的宗門身分")
        plainShot("rework-realm" + variant.suffix)

        scrollAboveTabBar(idQuery("realm-measure"), "體組成列的「量體組成」")
        plainShot("rework-realm-body" + variant.suffix)

        scrollAboveTabBar(idQuery("today-lifts"), "「今天」卡最下面那一列")
        require(element(id: "today-ripe"), "「今天」卡可以拔的那一列")
        require(element(id: "today-charges"), "「今天」卡大招那一列")
        plainShot("rework-realm-today" + variant.suffix)
    }

    // MARK: 園子

    func test園子一般尺寸() {
        shootGardens(.regular)
    }

    func test園子小螢幕() {
        shootGardens(.small)
    }

    func test園子最大字級() {
        shootGardens(.xxxl)
    }

    private func shootGardens(_ variant: Variant) {
        // 早上：昨天練的那一塊可以拔
        launch(["-rencanGarden", "-rencanGardenHour", "8"] + variant.arguments)
        seeStele(timeout: 60)
        openGardenPage()
        requireVisible(idQuery("garden-pull"), "可以拔的土堆", timeout: 20)
        requireVisible(idQuery("garden-fight"), "早上的「打關主」")
        plainShot("rework-garden-morning" + variant.suffix)

        // 還沒 5 點：平常的園子，土裡有一隻在睡；點土堆是晚上那一頁
        launch(["-rencanGarden", "-rencanGardenHour", "3"] + variant.arguments)
        seeStele(timeout: 60)
        openGardenPage()
        let bed = requireVisible(idQuery("garden-bed"), "還在睡的那塊土", timeout: 20)
        requireVisible(idQuery("garden-fight"), "園子的「打關主」")
        plainShot("rework-garden-yard" + variant.suffix)
        bed.tap()
        requireVisible(idQuery("garden-leave"), "晚上的「回園子」")
        requireVisible(idQuery("garden-fight"), "晚上的「打關主」")
        plainShot("rework-garden-night" + variant.suffix)

        // 空土：土裡沒東西、沒拔過、沒有大招
        launch(["-rencanSeed", "away"] + variant.arguments)
        seeStele(timeout: 60)
        openGardenPage()
        requireVisible(idQuery("garden-tip"), "空土的那一行字", timeout: 20)
        requireVisible(idQuery("garden-fight"), "沒大招時的「打關主」")
        XCTAssertNil(visibleElement(in: idQuery("garden-bed")), "空土的園子不該有土堆")
        plainShot("rework-garden-empty" + variant.suffix)
    }
}
