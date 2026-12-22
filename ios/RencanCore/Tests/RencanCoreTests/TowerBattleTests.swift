import XCTest

@testable import RencanCore

// 開著畫面一拍一拍打的那一套，跟離線結算要是同一個結果。假資料。

private func force(_ attack: Int) -> TowerForce {
    TowerForce(attack: attack)
}

private func atBoss(zone: Int = 0, charges: [MoveKey]) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.killsInFloor = TowerTables.killsPerFloor
    progress.charges = charges.map(\.rawValue)
    return progress
}

private func play(
    _ battle: inout TowerBattle, _ force: TowerForce, beats: Int, swing: TowerSwing = .standard
) -> [TowerEvent] {
    var events: [TowerEvent] = []
    for _ in 0..<beats {
        events += battle.advance(force: force, swing: swing)
    }
    return events
}

/// 關主已經掉下來、可以丟了。
private func facingBoss(_ progress: TowerProgress) -> TowerBattle {
    var battle = TowerBattle(progress: progress, force: force(100))
    _ = play(&battle, force(100), beats: TowerTables.entranceBeats)
    return battle
}

private func isWin(_ event: TowerEvent) -> Bool {
    if case .bossDefeated = event { return true }
    return false
}

final class TowerBattleTests: XCTestCase {
    func test揮一劍砍一下() {
        let mine = force(100)
        var progress = TowerProgress()
        progress.zone = 3
        var battle = TowerBattle(progress: progress, force: mine)
        let events = play(&battle, mine, beats: 30)
        XCTAssertEqual(events.first, .swung)
        // 第 6、18、30 拍砍到，第 1、13、25 拍出劍
        XCTAssertEqual(events.filter { $0 == .swung }.count, 3)
        let strikes = events.filter { $0 == .strike(damage: 120, isTap: false) }
        XCTAssertEqual(strikes.count, 3)
        XCTAssertNil(battle.target.weakness)
        XCTAssertEqual(battle.health, battle.target.maximumHealth - 360, accuracy: 0.001)
    }

    func test打倒之後揮完那一劍等一下再換下一隻() {
        let mine = force(1000)
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        XCTAssertEqual(play(&battle, mine, beats: 6).last, .defeated(stones: 1))
        XCTAssertEqual(battle.healthFraction, 0)
        XCTAssertEqual(play(&battle, mine, beats: 5), [.appeared])
        XCTAssertEqual(battle.progress.killsInFloor, 1)
        XCTAssertEqual(battle.healthFraction, 1)
        // 上一劍還有一拍才收，收完才出下一劍，所以一劍一劍的間隔不變
        XCTAssertEqual(play(&battle, mine, beats: 1), [])
        XCTAssertEqual(play(&battle, mine, beats: 1), [.swung])
    }

    func test有大招打滿十隻關主才出來() {
        let mine = force(1000)
        var progress = TowerProgress()
        progress.charges = ["squat"]
        var battle = TowerBattle(progress: progress, force: mine)
        // 一隻一劍十二拍，第十隻倒下再停五拍
        _ = play(&battle, mine, beats: 9 * 12 + 6 + TowerTables.respawnBeats)
        XCTAssertTrue(battle.target.isBoss)
        XCTAssertTrue(battle.isBossEntering)
        XCTAssertEqual(battle.target.weakness, .pull)
        XCTAssertEqual(battle.healthFraction, 1)
        XCTAssertEqual(battle.throwCharge(.legs), [])
        XCTAssertEqual(battle.progress.chargeTotal, 1)
    }

    func test沒有大招關主躲著接著打小怪() {
        let mine = force(1000)
        var battle = TowerBattle(progress: atBoss(charges: []), force: mine)
        XCTAssertFalse(battle.target.isBoss)
        _ = play(&battle, mine, beats: 12 * 30)
        XCTAssertFalse(battle.target.isBoss)
        XCTAssertEqual(battle.progress.totalKills, 30)
        XCTAssertEqual(battle.progress.floorIndex, 0)
        XCTAssertTrue(battle.progress.isBossReady)
        XCTAssertEqual(battle.progress.seenCodes, ["m11", "m12", "m13"])
        XCTAssertEqual(battle.throwCharge(.legs), [])
    }

    func test一發一格弱點兩格普通攻擊打不動() {
        let start = atBoss(charges: [.squat, .dead, .frontSquat])
        var battle = facingBoss(start)
        XCTAssertEqual(battle.tap(force: force(100)), [])
        XCTAssertEqual(play(&battle, force(100), beats: 600), [])
        XCTAssertEqual(battle.progress.bossCells, 20)
        let first = battle.throwCharge(.legs)
        XCTAssertEqual(first, [.thrown(.squat, cells: 1, isWeakness: false)])
        let second = battle.throwCharge(.pull)
        XCTAssertEqual(second, [.thrown(.dead, cells: 2, isWeakness: true)])
        XCTAssertEqual(battle.throwCharge(.pull), [])
        XCTAssertEqual(battle.progress.bossCells, 17)
        XCTAssertEqual(battle.healthFraction, 0.85, accuracy: 0.001)
        XCTAssertEqual(battle.progress.charges, ["frontSquat"])
        XCTAssertEqual(battle.progress.bossHits, ["squat": 1, "dead": 1])
    }

    func test丟完停一下躲起來血留著() {
        let mine = force(100)
        var battle = facingBoss(atBoss(charges: [.squat]))
        _ = battle.throwCharge(.legs)
        XCTAssertEqual(play(&battle, mine, beats: TowerTables.bossLeaveBeats - 1), [])
        XCTAssertFalse(battle.isBossEntering)
        XCTAssertEqual(play(&battle, mine, beats: 1), [.bossLeft, .appeared])
        XCTAssertFalse(battle.target.isBoss)
        XCTAssertEqual(battle.progress.bossCells, 19)
        XCTAssertEqual(battle.progress.bossHits, ["squat": 1])
        // 又練了一組：打完眼前這隻，關主帶著剩下的血回來
        var more = battle.progress
        more.charges = ["bench"]
        more.granted = ["2026-03-10": ["bench": 1]]
        battle.adoptCharges(from: more)
        XCTAssertEqual(battle.progress, more)
        while !battle.target.isBoss {
            _ = play(&battle, mine, beats: 1)
        }
        XCTAssertEqual(battle.progress.bossCells, 19)
    }

    func test正要躲起來又拿到大招就留下來() {
        let mine = force(100)
        var battle = facingBoss(atBoss(charges: [.squat]))
        _ = battle.throwCharge(.legs)
        _ = play(&battle, mine, beats: 3)
        var more = battle.progress
        more.charges = ["squat"]
        battle.adoptCharges(from: more)
        XCTAssertEqual(play(&battle, mine, beats: TowerTables.bossLeaveBeats * 2), [])
        XCTAssertEqual(battle.throwCharge(.legs).count, 1)
    }

    func test打倒就換層多丟的不浪費() {
        let mine = force(100)
        var start = atBoss(charges: Array(repeating: .dead, count: 5))
        start.bossCells = 3
        start.bossHits = ["squat": 17]
        var battle = facingBoss(start)
        XCTAssertEqual(battle.throwCharge(.pull).count, 1)
        // 剩一格，弱點也只打掉一格
        let last = battle.throwCharge(.pull)
        XCTAssertEqual(last.first, .thrown(.dead, cells: 1, isWeakness: true))
        guard case .bossDefeated(let cleared, let stones)? = last.last else {
            return XCTFail("該打倒了")
        }
        XCTAssertEqual(cleared.bossHits, ["squat": 17, "dead": 2])
        XCTAssertEqual(cleared.bossCells, 0)
        XCTAssertEqual(cleared.floor, 0)
        XCTAssertEqual(stones, 10)
        XCTAssertEqual(battle.shownProgress, cleared)
        XCTAssertEqual(battle.healthFraction, 0)
        XCTAssertEqual(battle.throwCharge(.pull), [])
        XCTAssertEqual(battle.progress.chargeTotal, 3)
        XCTAssertEqual(play(&battle, mine, beats: TowerTables.respawnBeats), [.appeared])
        XCTAssertEqual(battle.shownProgress, battle.progress)
        XCTAssertFalse(battle.target.isBoss)
        XCTAssertEqual(battle.progress.floor, 1)
        XCTAssertEqual(battle.progress.killsInFloor, 0)
        XCTAssertEqual(battle.progress.bossCells, 20)
        XCTAssertEqual(battle.progress.bossHits, [:])
        XCTAssertEqual(battle.progress.bossWeakness, .legs)
    }

    func test十層換區六區換輪() {
        for (zone, next) in [(1, (round: 0, zone: 2)), (5, (round: 1, zone: 0))] {
            var start = atBoss(zone: zone, charges: [.squat])
            start.floor = 9
            start.bossCells = 1
            var battle = facingBoss(start)
            XCTAssertTrue(battle.throwCharge(.legs).contains(where: isWin))
            XCTAssertEqual(battle.progress.round, next.round)
            XCTAssertEqual(battle.progress.zone, next.zone)
            XCTAssertEqual(battle.progress.floor, 0)
            XCTAssertEqual(battle.progress.seenCodes, ["b" + String(zone + 1)])
        }
    }

    func test點小怪多打一下() {
        let mine = force(100)
        var progress = TowerProgress()
        progress.zone = 1
        var battle = TowerBattle(progress: progress, force: mine)
        let full = battle.health
        XCTAssertEqual(battle.tap(force: mine), [.strike(damage: 10, isTap: true)])
        XCTAssertEqual(battle.health, full - 10, accuracy: 0.001)
    }

    func test打到一半換擺設不動戰況() {
        var battle = facingBoss(atBoss(charges: [.squat, .squat]))
        _ = battle.throwCharge(.legs)
        var spent = TowerProgress()
        spent.stones = 5
        spent.ownedDecor = ["d01"]
        battle.adoptSpending(from: spent)
        XCTAssertEqual(battle.progress.bossCells, 19)
        XCTAssertEqual(battle.progress.chargeTotal, 1)
        XCTAssertEqual(battle.progress.stones, 5)
        XCTAssertEqual(battle.progress.ownedDecor, ["d01"])
    }

    func test開著看跟離線打倒的隻數一樣() {
        for (zone, attack) in [(0, 10), (0, 1000), (1, 700), (2, 300), (5, 2500)] {
            var start = TowerProgress()
            start.zone = zone
            var battle = TowerBattle(progress: start, force: force(attack))
            _ = play(&battle, force(attack), beats: 36_000)
            start.lastSettledAt = 0
            let power = TowerPower(points: attack, trainDays: 0)
            let settled = TowerEngine.settle(start, power: power, now: 3600).progress
            let watched = Double(battle.progress.totalKills)
            XCTAssertEqual(watched, Double(settled.totalKills), accuracy: 1)
            XCTAssertEqual(battle.progress.killsInFloor, settled.killsInFloor)
        }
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

    func test每一境都在第五百四十毫秒扣血一劍是戰力的一點二倍() {
        for (index, swing) in TowerSwing.byRealm.enumerated() {
            let mine = force(100)
            var battle = TowerBattle(progress: TowerProgress(), force: mine)
            let full = battle.health
            var hitAt: Double?
            for beat in 0..<swing.beats where hitAt == nil {
                let events = battle.advance(force: mine, swing: swing)
                guard battle.health < full else { continue }
                XCTAssertTrue(events.contains(.strike(damage: 120, isTap: false)), "\(index)")
                // 畫面上揮劍的起點往前挪 headStart，所以要加回來
                hitAt = Double(beat) * TowerTables.beatSeconds + swing.headStart
            }
            XCTAssertEqual(hitAt ?? 0, 0.54, accuracy: 0.0001, "第 \(index) 境")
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
