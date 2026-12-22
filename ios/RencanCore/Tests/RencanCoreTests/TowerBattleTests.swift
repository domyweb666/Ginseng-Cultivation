import XCTest

@testable import RencanCore

// 開著戰場一拍一拍走的那一套：只有關主，只吃大招。全部是假資料。

private func atBoss(zone: Int = 0, floor: Int = 0, charges: [MoveKey]) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.floor = floor
    progress.charges = charges.map(\.rawValue)
    return progress
}

private func play(_ battle: inout TowerBattle, beats: Int) -> [TowerEvent] {
    var events: [TowerEvent] = []
    for _ in 0..<beats {
        events += battle.advance()
    }
    return events
}

/// 關主已經掉下來、可以丟了。
private func facingBoss(_ progress: TowerProgress) -> TowerBattle {
    var battle = TowerBattle(progress: progress)
    _ = play(&battle, beats: TowerTables.entranceBeats)
    return battle
}

/// 剩一格血，丟一發打倒，回傳拿到什麼。
private func win(_ start: TowerProgress) throws -> (reward: TowerReward, after: TowerProgress) {
    var weak = start
    weak.bossCells = 1
    weak.charges = ["squat"]
    var battle = facingBoss(weak)
    let rewards = battle.throwCharge(.legs).compactMap { event -> TowerReward? in
        guard case .bossDefeated(_, let reward) = event else { return nil }
        return reward
    }
    return (reward: try XCTUnwrap(rewards.first), after: battle.progress)
}

final class TowerBattleTests: XCTestCase {
    func test一進來就是關主掉完才能丟() {
        var battle = TowerBattle(progress: atBoss(charges: [.squat]))
        XCTAssertEqual(battle.target.code, "b1")
        XCTAssertEqual(battle.target.name, "破掃帚精")
        XCTAssertEqual(battle.target.weakness, .pull)
        XCTAssertTrue(battle.isBossEntering)
        XCTAssertEqual(battle.throwCharge(.legs), [])
        XCTAssertEqual(battle.progress.chargeTotal, 1)
        XCTAssertEqual(play(&battle, beats: TowerTables.entranceBeats), [])
        XCTAssertFalse(battle.isBossEntering)
        XCTAssertEqual(battle.beat, 0)
        XCTAssertEqual(battle.throwCharge(.legs).count, 1)
    }

    func test沒有大招關主一樣站著() {
        var battle = facingBoss(atBoss(charges: []))
        XCTAssertEqual(play(&battle, beats: 600), [])
        XCTAssertEqual(battle.beat, 600)
        XCTAssertEqual(battle.target.code, "b1")
        XCTAssertEqual(battle.throwCharge(.legs), [])
        XCTAssertEqual(battle.progress, atBoss(charges: []))
    }

    func test一發一格弱點兩格() {
        var battle = facingBoss(atBoss(charges: [.squat, .dead, .frontSquat]))
        let first = battle.throwCharge(.legs)
        XCTAssertEqual(first, [.thrown(.squat, cells: 1, isWeakness: false)])
        let second = battle.throwCharge(.pull)
        XCTAssertEqual(second, [.thrown(.dead, cells: 2, isWeakness: true)])
        XCTAssertEqual(battle.throwCharge(.pull), [])
        XCTAssertEqual(battle.progress.bossCells, 17)
        XCTAssertEqual(battle.progress.charges, ["frontSquat"])
        XCTAssertEqual(battle.progress.bossHits, ["squat": 1, "dead": 1])
    }

    func test丟完血留著又練了一組接著打() {
        var battle = facingBoss(atBoss(charges: [.squat]))
        _ = battle.throwCharge(.legs)
        XCTAssertEqual(play(&battle, beats: 100), [])
        var more = battle.progress
        more.charges = ["bench"]
        more.granted = ["2026-03-10": ["bench": 1]]
        battle.adoptCharges(from: more)
        XCTAssertEqual(battle.progress, more)
        XCTAssertEqual(battle.throwCharge(.push).count, 1)
        XCTAssertEqual(battle.progress.bossCells, 18)
    }

    func test補發大招不動打到哪() {
        var battle = facingBoss(atBoss(charges: [.squat, .squat]))
        _ = battle.throwCharge(.legs)
        var other = TowerProgress()
        other.zone = 3
        other.charges = ["plank"]
        battle.adoptCharges(from: other)
        XCTAssertEqual(battle.progress.zone, 0)
        XCTAssertEqual(battle.progress.bossCells, 19)
        XCTAssertEqual(battle.progress.charges, ["plank"])
    }

    func test打倒就換層多丟的不浪費() {
        var start = atBoss(floor: 4, charges: Array(repeating: .dead, count: 5))
        start.bossCells = 3
        start.bossHits = ["squat": 17]
        var battle = facingBoss(start)
        XCTAssertEqual(battle.throwCharge(.pull).count, 1)
        // 剩一格，弱點也只打掉一格
        let last = battle.throwCharge(.pull)
        XCTAssertEqual(last.first, .thrown(.dead, cells: 1, isWeakness: true))
        guard case .bossDefeated(let cleared, _)? = last.last else {
            return XCTFail("該打倒了")
        }
        XCTAssertEqual(cleared.bossHits, ["squat": 17, "dead": 2])
        XCTAssertEqual(cleared.bossCells, 0)
        XCTAssertEqual(cleared.floor, 4)
        XCTAssertEqual(battle.shownProgress, cleared)
        XCTAssertFalse(battle.isBossEntering)
        XCTAssertEqual(battle.throwCharge(.pull), [])
        XCTAssertEqual(battle.progress.chargeTotal, 3)
        XCTAssertEqual(play(&battle, beats: TowerTables.respawnBeats), [.appeared])
        XCTAssertEqual(battle.shownProgress, battle.progress)
        XCTAssertTrue(battle.isBossEntering)
        XCTAssertEqual(battle.progress.floor, 5)
        XCTAssertEqual(battle.progress.bossCells, 20)
        XCTAssertEqual(battle.progress.bossHits, [:])
        XCTAssertEqual(battle.target.weakness, .legs)
    }

    func test十層換區六區換輪() throws {
        for (zone, next) in [(1, (round: 0, zone: 2)), (5, (round: 1, zone: 0))] {
            let after = try win(atBoss(zone: zone, floor: 9, charges: [])).after
            XCTAssertEqual(after.round, next.round)
            XCTAssertEqual(after.zone, next.zone)
            XCTAssertEqual(after.floor, 0)
            XCTAssertEqual(after.seenCodes, ["b" + String(zone + 1)])
        }
    }
}

final class TowerRewardTests: XCTestCase {
    func test每一區第一隻關主給土() throws {
        for zone in 0..<TowerTables.zoneCount {
            let start = atBoss(zone: zone, charges: [])
            let result = try win(start)
            XCTAssertEqual(result.reward.soil, GardenTables.soils[zone + 1])
            XCTAssertEqual(result.reward.soil?.bossName, TowerTables.zones[zone].bossName)
            // 給的那一種，就是多出來的那一種
            XCTAssertEqual(GardenEngine.soilCount(start), zone + 1)
            XCTAssertEqual(GardenEngine.soilCount(result.after), zone + 2)
        }
    }

    func test第二隻和第二輪不給土() throws {
        XCTAssertNil(try win(atBoss(zone: 2, floor: 1, charges: [])).reward.soil)
        var second = atBoss(charges: [])
        second.round = 1
        XCTAssertNil(try win(second).reward.soil)
    }

    func test每五隻送一件有了的跳過() throws {
        XCTAssertNil(try win(atBoss(floor: 3, charges: [])).reward.decor)
        let fifth = try win(atBoss(floor: 4, charges: []))
        XCTAssertEqual(fifth.reward.decor?.code, "d01")
        XCTAssertEqual(fifth.after.ownedDecor, ["d01"])
        var owned = atBoss(zone: 1, floor: 9, charges: [])
        owned.ownedDecor = ["d01", "d03"]
        let next = try win(owned)
        XCTAssertEqual(next.reward.decor?.code, "d02")
        XCTAssertEqual(next.after.ownedDecor, ["d01", "d03", "d02"])
    }

    func test十件都有了就沒有() throws {
        var full = atBoss(floor: 4, charges: [])
        full.ownedDecor = TowerTables.decor.map(\.code)
        let result = try win(full)
        XCTAssertNil(result.reward.decor)
        XCTAssertEqual(result.after.ownedDecor.count, 10)
    }

    func test從頭打到第二輪拿滿六種土十件擺設() throws {
        var progress = TowerProgress()
        var soils: [Int] = []
        for _ in 0..<70 {
            let result = try win(progress)
            soils += [result.reward.soil?.index].compactMap { $0 }
            progress = result.after
        }
        XCTAssertEqual(soils, [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(progress.ownedDecor, TowerTables.decor.map(\.code))
        XCTAssertEqual(progress.floorIndex, 70)
    }
}

final class TowerSwingTests: XCTestCase {
    func test元嬰那一套一點二秒第五百四十毫秒砍到() {
        let swing = TowerSwing.standard
        XCTAssertEqual(swing.frameMilliseconds.count, 20)
        XCTAssertEqual(swing.seconds, 1.2, accuracy: 0.0001)
        XCTAssertEqual(swing.hitSeconds, 0.54, accuracy: 0.0001)
        XCTAssertEqual(swing.beats, 12)
        XCTAssertEqual(swing.hitBeat, 5)
        XCTAssertEqual(swing.frame(at: 0.545), 10)
    }

    func test每一境砍到的拍子加上提早的時間都是第五百四十毫秒() {
        for (index, swing) in TowerSwing.byRealm.enumerated() {
            let hitAt = Double(swing.hitBeat) * TowerTables.beatSeconds + swing.headStart
            XCTAssertEqual(hitAt, 0.54, accuracy: 0.0001, "第 \(index) 境")
        }
    }

    func test六境的拼圖都在而且放得下二十九格() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Rencan/Resources/TowerHero")
        for (index, swing) in TowerSwing.byRealm.enumerated() {
            XCTAssertEqual(swing.frameMilliseconds.count + TowerIdle.frameCount, 29)
            let data = try Data(contentsOf: folder.appendingPathComponent("hero-r\(index).webp"))
            let bytes = [UInt8](data.prefix(30))
            // WebP 的 VP8X 檔頭：第 24 到 29 個位元組是寬與高減一
            XCTAssertEqual(String(bytes: bytes[12..<16], encoding: .ascii), "VP8X")
            let sizes = [24, 27].map { start in
                Int(bytes[start]) + Int(bytes[start + 1]) * 256 + Int(bytes[start + 2]) * 65_536 + 1
            }
            XCTAssertEqual(sizes, [2880, 2400], "第 \(index) 境")
        }
    }

    func test照每一格的長度換格揮完沒有格() {
        let swing = TowerSwing(frameMilliseconds: [100, 50, 150], hitFrame: 2)
        XCTAssertEqual(swing.frame(at: 0), 0)
        XCTAssertEqual(swing.frame(at: 0.12), 1)
        XCTAssertEqual(swing.frame(at: 0.29), 2)
        XCTAssertNil(swing.frame(at: 0.31))
        XCTAssertNil(swing.frame(at: -1))
        XCTAssertNil(swing.frame(at: .nan))
    }

    func test六境都有一套離譜的序號用第一套() {
        XCTAssertEqual(TowerSwing.byRealm.count, 6)
        XCTAssertEqual(TowerSwing.forRealm(nil), TowerSwing.byRealm[0])
        XCTAssertEqual(TowerSwing.forRealm(99), TowerSwing.byRealm[0])
        for swing in TowerSwing.byRealm {
            XCTAssertEqual(swing.milliseconds % 100, 0)
        }
    }

    func test離譜的數字夾回來() {
        let odd = TowerSwing(frameMilliseconds: [], hitFrame: 99)
        XCTAssertEqual(odd.beats, 1)
        XCTAssertEqual(odd.hitFrame, 0)
    }

    func test待機來回播() {
        let frames = (0..<17).map { TowerIdle.frame(at: (Double($0) + 0.5) / 6, count: 9) }
        XCTAssertEqual(Array(frames.prefix(9)), Array(0..<9))
        XCTAssertEqual(frames[9], 7)
        XCTAssertEqual(frames[15], 1)
        XCTAssertEqual(frames[16], 0)
        XCTAssertEqual(TowerIdle.frame(at: 5, count: 1), 0)
    }
}
