import XCTest

@testable import RencanCore

// 戰場畫面要的東西：大招圓鈕、打贏的卡。全部是假資料。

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
