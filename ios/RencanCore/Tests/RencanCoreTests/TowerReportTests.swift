import XCTest

@testable import RencanCore

// 妖怪廚房畫面要的東西：大招圓鈕、打贏的卡、換擺設。全部是假資料。

final class TowerSlotTests: XCTestCase {
    func test四顆照順序先拿到的先丟() {
        var progress = TowerProgress()
        progress.charges = ["frontSquat", "dead", "squat", "sword"]
        let slots = TowerReporter.slots(progress)
        XCTAssertEqual(slots.map(\.group), MoveGroup.allCases)
        XCTAssertEqual(slots.map(\.count), [2, 0, 1, 0])
        XCTAssertEqual(slots.map { $0.next?.key }, [.frontSquat, nil, .dead, nil])
        // 第一層的關主怕拉
        XCTAssertEqual(slots.map(\.isWeakness), [false, false, true, false])
        XCTAssertEqual(progress.chargeCount(.legs), 2)
        XCTAssertEqual(progress.chargeCount(.home), 0)
    }

    func test打贏的卡照功法的順序列() {
        var progress = TowerProgress()
        progress.bossHits = ["plank": 1, "squat": 4, "dead": 0]
        let hits = TowerReporter.hits(progress)
        XCTAssertEqual(hits.map { $0.move.key }, [.squat, .plank])
        XCTAssertEqual(hits.map { $0.count }, [4, 1])
    }
}

final class TowerShopTests: XCTestCase {
    func test靈石夠就換到扣掉價錢() {
        var progress = TowerProgress()
        progress.stones = 10_300
        progress.totalKills = 77
        guard case .bought(let next) = TowerReporter.buy("d01", progress: progress) else {
            return XCTFail("應該換得到")
        }
        XCTAssertEqual(next.stones, 300)
        XCTAssertEqual(next.ownedDecor, ["d01"])
        XCTAssertEqual(next.totalKills, 77)
    }

    func test靈石不夠告訴你還差幾顆() {
        var progress = TowerProgress()
        progress.stones = 250
        XCTAssertEqual(TowerReporter.buy("d01", progress: progress), .notEnough(missing: 9750))
    }

    func test換過的不會再扣一次() {
        var progress = TowerProgress()
        progress.stones = 50_000
        progress.ownedDecor = ["d01"]
        XCTAssertEqual(TowerReporter.buy("d01", progress: progress), .alreadyOwned)
    }

    func test不認得的代號換不到() {
        var progress = TowerProgress()
        progress.stones = 99_999
        XCTAssertEqual(TowerReporter.buy("sword", progress: progress), .unknown)
    }
}
