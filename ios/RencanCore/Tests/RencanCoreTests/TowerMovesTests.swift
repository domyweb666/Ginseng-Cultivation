import XCTest

@testable import RencanCore

// 每一門功法都是一招（2026-12-22）。全部是假資料。

private func digest(_ keys: [MoveKey]) throws -> Digest {
    let lifts = keys.map { key in
        LiftEntry(
            id: key.rawValue, date: "2026-03-10", move: key, kg: key == .squat ? 100 : 60,
            reps: 20, sets: 3
        )
    }
    let entry = MeasurementEntry(
        id: "2026-03-01", date: "2026-03-01", weightKg: 70, bodyFatPercent: 15
    )
    return try Digest(
        measurements: [entry], lifts: lifts, heightCm: 174, sex: .male, today: "2026-03-11"
    )
}

final class TowerMovesTests: XCTestCase {
    func test練過的照順序排沒練過是空的() throws {
        let mine = try digest([.hipThrust, .squat, .frontSquat])
        let legs = TowerMoves.trained(.legs, in: mine.moveCards).map(\.key)
        XCTAssertEqual(legs, [.squat, .frontSquat, .hipThrust])
        XCTAssertEqual(TowerMoves.trained(.home, in: mine.moveCards), [])
    }

    func test十九門的字不重複() {
        let all = MoveKey.allCases.map(TowerMoves.glyph)
        XCTAssertEqual(all.count, 19)
        XCTAssertEqual(Set(all).count, 19)
        XCTAssertTrue(all.allSatisfy { $0.count == 1 })
    }

    func test十九門都有特效資料與圖() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Rencan/Resources/TowerSkills")
        let data = try Data(contentsOf: folder.appendingPathComponent("TowerSkills.json"))
        let table = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(table.keys), Set(MoveKey.allCases.map(\.rawValue)))
        for key in MoveKey.allCases {
            let file = folder.appendingPathComponent("fx-\(key.rawValue).webp")
            XCTAssertTrue(FileManager.default.fileExists(atPath: file.path), key.rawValue)
        }
    }
}
