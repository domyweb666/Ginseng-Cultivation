import XCTest

@testable import RencanCore

// 練過的每一門功法都是一招、同一排輪流放（2026-12-22）。全部是假資料。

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

/// 打幾拍，每放一次就記下那一排放的是哪一個字。
private func glyphs(_ digest: Digest, beats: Int) -> [MoveGroup: String] {
    // 只算有在打的拍子，換下一隻妖怪停的那幾拍不算
    var progress = TowerProgress()
    progress.zone = 5
    let force = TowerForce(power: TowerPower(digest: digest), progress: progress)
    var battle = TowerBattle(progress: progress, force: force)
    var shown: [MoveGroup: String] = [:]
    while battle.beat < beats {
        for event in battle.advance(force: force, swing: .standard) {
            guard case .skill(let group, _) = event else { continue }
            let moves = TowerMoves.trained(group, in: digest.moveCards)
            let move = TowerMoves.next(in: moves, after: battle.casts(group) - 1)
            shown[group, default: ""] += move.map { TowerMoves.glyph($0.key) } ?? "？"
        }
    }
    return shown
}

final class TowerMovesTests: XCTestCase {
    func test四圈的字照順序輪換() throws {
        // 記的順序是亂的，輪的時候照 Tables.moves
        let barbell: [MoveKey] = [.hipThrust, .squat, .frontSquat, .ohp, .bench, .dead]
        let shown = glyphs(try digest(barbell + [.plank, .pushUp]), beats: 300)
        XCTAssertEqual(shown[.legs], "樁鼎橋樁鼎橋樁鼎橋樁")
        XCTAssertEqual(shown[.push], "掌托掌托掌托")
        XCTAssertEqual(shown[.pull], "拔拔拔拔拔")
        XCTAssertEqual(shown[.home], "虎鐵虎鐵虎鐵虎鐵虎鐵虎鐵")
    }

    func test放完那一刻圈裡就換下一門() throws {
        let mine = try digest([.squat, .frontSquat])
        let force = TowerForce(power: TowerPower(digest: mine), progress: TowerProgress())
        var progress = TowerProgress()
        progress.zone = 5
        var battle = TowerBattle(progress: progress, force: force)
        let moves = TowerMoves.trained(.legs, in: mine.moveCards)
        for _ in 0..<29 {
            _ = battle.advance(force: force, swing: .standard)
        }
        XCTAssertEqual(TowerMoves.next(in: moves, after: battle.casts(.legs))?.key, .squat)
        _ = battle.advance(force: force, swing: .standard)
        XCTAssertEqual(TowerMoves.next(in: moves, after: battle.casts(.legs))?.key, .frontSquat)
    }

    func test都沒練過沒有招可放() throws {
        let mine = try digest([.squat])
        XCTAssertEqual(TowerMoves.trained(.home, in: mine.moveCards), [])
        XCTAssertNil(TowerMoves.next(in: [], after: 3))
        XCTAssertNil(glyphs(mine, beats: 300)[.home])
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

    func test多練幾門傷害的算法不變() throws {
        // 同一排多練一門比較弱的：級數上限、每秒加成、放招的次數都跟只練一門一樣
        let one = TowerPower(digest: try digest([.squat]))
        let two = TowerPower(digest: try digest([.squat, .frontSquat]))
        XCTAssertEqual(one.levelCap(.legs), two.levelCap(.legs))
        let single = TowerForce(attack: 500, levels: [.legs: 7])
        XCTAssertEqual(single.skillDamage(.legs, against: nil), 500 * 0.07 * 3, accuracy: 0.001)
        XCTAssertEqual(single.multiplier(against: nil), 1.07, accuracy: 0.001)
    }
}
