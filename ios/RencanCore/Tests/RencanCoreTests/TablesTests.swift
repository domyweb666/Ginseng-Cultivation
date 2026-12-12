import XCTest

@testable import RencanCore

/// 功法、等級、宗門的名字與天數跟網頁版 index.html L203–230 一字不差；
/// 境界與修為的數字照 .vibe/修為制規則.md 第二、三、七節。表裡任何一格抄錯，這裡會紅。
final class TablesTests: XCTestCase {
    private func thresholds(of key: MoveKey) throws -> [Double] {
        try XCTUnwrap(Tables.moves.first { $0.key == key }).thresholds
    }

    func test六個境界的名字照修為制規則() {
        let names = ["築基", "金丹", "元嬰", "化神", "渡劫", "飛升"]
        XCTAssertEqual(Tables.realms.map(\.name), names)
    }

    func test六個境界的說明句照修為制規則() {
        let summaries = ["初入仙途", "靈氣凝聚", "脫離凡體", "神識成形", "承受天劫", "飄然成仙"]
        XCTAssertEqual(Tables.realms.map(\.summary), summaries)
    }

    func test天梯上六個境界的白話描述() {
        let lower = ["還是小菜雞", "看得出有在練", "朋友開始問你怎麼練"]
        let upper = ["健身房的老面孔", "路人會回頭看", "練到天花板了"]
        XCTAssertEqual(Tables.realms.map(\.plainNote), lower + upper)
    }

    func test十八期的修為門檻照修為制規則() {
        let lower = [0, 60, 300, 800, 1200, 1700, 2300, 3400, 4700]
        let upper = [6300, 7700, 9300, 11_000, 12_500, 14_000, 15_500, 18_000, 21_000]
        XCTAssertEqual(Tables.stageThresholds, lower + upper)
    }

    func test修為門檻一個大境界三期而且一路遞增() {
        let thresholds = Tables.stageThresholds
        XCTAssertEqual(thresholds.count, Tables.realms.count * Tables.stages.count)
        XCTAssertEqual(thresholds.first, 0)
        for (lower, higher) in zip(thresholds, thresholds.dropFirst()) {
            XCTAssertLessThan(lower, higher)
        }
    }

    func test修為三份的換算數字照修為制規則() {
        XCTAssertEqual(Tables.pointsPerTrainDay, 10)
        XCTAssertEqual(Tables.moveLevelPoints, [0, 50, 150, 300, 500, 750])
        XCTAssertEqual(Tables.moveLevelPoints.count, Tables.levelNames.count)
        XCTAssertEqual(Tables.physiquePointsScale, 1000)
        XCTAssertEqual(Tables.physiqueShareCap, 0.998)
    }

    func test三個期別的名字照網頁版() {
        XCTAssertEqual(Tables.stages, ["初期", "中期", "後期"])
    }

    func test六個功法等級的名字照網頁版() {
        let names = ["未入門", "入門", "小成", "大成", "圓滿", "化境"]
        XCTAssertEqual(Tables.levelNames, names)
    }

    // 2026-11-18 擴成十二門，照腿、推、拉排，每排四門；2026-12-12 加第四排居家七門。

    func test十九門功法的功法名照腿推拉居家排() {
        let legs = ["坐馬樁", "抱鼎樁", "探海式", "架橋式"]
        let push = ["推山掌", "推月掌", "托天式", "撐柱式"]
        let pull = ["拔山式", "挽弓式", "攀雲梯", "捧丹手"]
        let home = ["伏虎式", "鯉躍式", "蹲山樁", "弓步樁", "拱月橋", "鵬展翅", "鐵板橋"]
        XCTAssertEqual(Tables.moves.map(\.artName), legs + push + pull + home)
    }

    func test十九門功法的動作名照腿推拉居家排() {
        let legs = ["深蹲", "前蹲", "羅馬尼亞硬舉", "臀推"]
        let push = ["臥推", "上斜臥推", "肩推", "雙槓撐體"]
        let pull = ["硬舉", "划船", "引體向上", "槓鈴彎舉"]
        let home = ["伏地挺身", "仰臥起坐", "徒手深蹲", "弓箭步", "臀橋", "超人式", "棒式"]
        XCTAssertEqual(Tables.moves.map(\.name), legs + push + pull + home)
    }

    func test原本六門的代號沒變存檔還讀得到() {
        let keys = ["squat", "dead", "bench", "ohp", "row", "pull"]
        for key in keys {
            XCTAssertNotNil(Tables.moves.first { $0.key.rawValue == key }, key)
        }
    }

    func test腿推拉每排四門居家七門() {
        for group in MoveGroup.gymRows {
            XCTAssertEqual(Tables.moves.filter { $0.group == group }.count, 4, group.rawValue)
        }
        XCTAssertEqual(Tables.moves.filter { $0.group == .home }.count, 7)
        XCTAssertEqual(Tables.moves.count, MoveKey.allCases.count)
    }

    func test新六門的男性門檻照草案() throws {
        XCTAssertEqual(try thresholds(of: .frontSquat), [0.55, 0.7, 0.9, 1.05, 1.45])
        XCTAssertEqual(try thresholds(of: .romanianDeadlift), [0.75, 0.95, 1.1, 1.5, 1.9])
        XCTAssertEqual(try thresholds(of: .hipThrust), [0.75, 1.0, 1.25, 1.5, 2.0])
        XCTAssertEqual(try thresholds(of: .inclineBench), [0.4, 0.6, 0.8, 1.0, 1.2])
        XCTAssertEqual(try thresholds(of: .dip), [1.1, 1.27, 1.4, 1.6, 1.83])
        XCTAssertEqual(try thresholds(of: .curl), [0.25, 0.35, 0.5, 0.6, 0.7])
    }

    func test每門功法的門檻由低到高() {
        for move in Tables.moves {
            for sex in [Sex.male, Sex.female] {
                let values = move.thresholds(for: sex)
                XCTAssertEqual(values.count, Tables.levelNames.count - 1, move.name)
                XCTAssertEqual(values, values.sorted(), move.name)
            }
        }
    }

    func test坐馬樁深蹲的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .squat), [0.75, 1.0, 1.25, 1.5, 2.0])
    }

    func test拔山式硬舉的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .dead), [1.0, 1.25, 1.5, 2.0, 2.5])
    }

    func test推山掌臥推的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .bench), [0.5, 0.75, 1.0, 1.25, 1.5])
    }

    func test托天式肩推的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .ohp), [0.35, 0.5, 0.65, 0.8, 1.0])
    }

    func test挽弓式划船的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .row), [0.5, 0.75, 1.0, 1.25, 1.5])
    }

    func test攀雲梯引體向上的五階門檻照網頁版() throws {
        XCTAssertEqual(try thresholds(of: .pull), [1.03, 1.17, 1.33, 1.5, 1.67])
    }

    func test攀雲梯撐柱式和居家七門把自身體重算進負重() {
        let keys = Tables.gymMoves.filter(\.usesBodyweight).map(\.key)
        XCTAssertEqual(keys, [.dip, .pull])
        XCTAssertTrue(Tables.moves.filter { $0.group == .home }.allSatisfy(\.usesBodyweight))
    }

    func test六個宗門身分的名字照網頁版() {
        let names = ["雜役弟子", "外門弟子", "內門弟子", "真傳弟子", "長老", "太上長老"]
        XCTAssertEqual(Tables.ranks.map(\.name), names)
    }

    func test六個宗門身分要的修煉天數照網頁版() {
        XCTAssertEqual(Tables.ranks.map(\.requiredDays), [0, 8, 24, 50, 150, 300])
    }

    /// 序號照新的六境：真傳弟子要金丹（1）、長老要元嬰（2）、太上長老要化神（3），內門以下不看境界。
    func test六個宗門身分要的境界照修為制規則() {
        XCTAssertEqual(Tables.ranks.map(\.requiredRealmIndex), [-1, -1, -1, 1, 2, 3])
        let names = Tables.ranks.suffix(3).map { Tables.realms[$0.requiredRealmIndex].name }
        XCTAssertEqual(names, ["金丹", "元嬰", "化神"])
    }

    func test後三階的說明句跟著境界名() {
        let notes = ["結成金丹，宗門重點栽培", "元嬰已成，坐鎮一方", "化神有成，宗門底蘊"]
        XCTAssertEqual(Tables.ranks.suffix(3).map(\.note), notes)
    }
}
