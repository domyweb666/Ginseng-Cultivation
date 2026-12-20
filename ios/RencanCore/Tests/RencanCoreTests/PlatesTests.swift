import XCTest

@testable import RencanCore

/// 記一筆表單上那支槓鈴要掛哪些槓片（2026-12-20 手感層）。
final class PlatesTests: XCTestCase {
    func test空槓20公斤一片都沒有() {
        XCTAssertEqual(Plates.perSide(totalKg: 20, barKg: Plates.barKg), [])
    }

    func test加2點5公斤一邊多一片1點25() {
        XCTAssertEqual(Plates.perSide(totalKg: 22.5, barKg: Plates.barKg), [1.25])
    }

    func test一百公斤一邊是25加15() {
        XCTAssertEqual(Plates.perSide(totalKg: 100, barKg: Plates.barKg), [25, 15])
    }

    func test102點5公斤一邊是25加15加1點25() {
        XCTAssertEqual(Plates.perSide(totalKg: 102.5, barKg: Plates.barKg), [25, 15, 1.25])
    }

    func test比空槓輕一片都沒有() {
        XCTAssertEqual(Plates.perSide(totalKg: 10, barKg: Plates.barKg), [])
    }

    func test額外負重沒有槓直接拆一半() {
        XCTAssertEqual(Plates.perSide(totalKg: 10, barKg: 0), [5])
    }

    func test從空槓一路加2點5加到100公斤跟直接算一樣() {
        var totalKg = Plates.barKg
        for _ in 0..<32 {
            totalKg += 2.5
        }
        XCTAssertEqual(Plates.perSide(totalKg: totalKg, barKg: Plates.barKg), [25, 15])
    }

    func test離譜的重量最多畫十二片不會當掉() {
        let plates = Plates.perSide(totalKg: 1e300, barKg: Plates.barKg)
        XCTAssertEqual(plates.count, Plates.maximumPerSide)
        XCTAssertEqual(Plates.perSide(totalKg: .infinity, barKg: Plates.barKg), [])
        XCTAssertEqual(Plates.perSide(totalKg: .nan, barKg: Plates.barKg), [])
    }
}
