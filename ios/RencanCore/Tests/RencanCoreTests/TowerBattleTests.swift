import XCTest

@testable import RencanCore

// 開著畫面一拍一拍打的那一套，跟離線結算要是同一個結果。假資料。

private func force(_ attack: Int, _ levels: [MoveGroup: Int] = [:]) -> TowerForce {
    TowerForce(attack: attack, levels: levels)
}

private func atBoss(zone: Int) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.killsInFloor = TowerTables.killsPerFloor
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

private func isWin(_ event: TowerEvent) -> Bool {
    if case .bossDefeated = event { return true }
    return false
}

private func isLoss(_ event: TowerEvent) -> Bool {
    if case .bossEscaped = event { return true }
    return false
}

final class TowerBattleTests: XCTestCase {
    func test揮一劍砍一下冷卻到了自動放招() {
        let mine = force(100, [.legs: 10])
        var progress = TowerProgress()
        progress.zone = 3
        var battle = TowerBattle(progress: progress, force: mine)
        let events = play(&battle, mine, beats: 30)
        XCTAssertEqual(events.first, .swung)
        // 第 6、18、30 拍砍到，第 1、13、25 拍出劍
        XCTAssertEqual(events.filter { $0 == .swung }.count, 3)
        let strikes = events.filter { $0 == .strike(damage: 120, isTap: false) }
        XCTAssertEqual(strikes.count, 3)
        let target = battle.target
        let damage = mine.skillDamage(.legs, against: target.weakness)
        XCTAssertEqual(events.last, .skill(.legs, damage: damage))
        XCTAssertEqual(battle.health, target.maximumHealth - 360 - damage, accuracy: 0.001)
    }

    func test打倒之後揮完那一劍等一下再換下一隻() {
        let mine = force(1000)
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        XCTAssertEqual(play(&battle, mine, beats: 6).last, .defeated(stones: 2))
        XCTAssertEqual(battle.healthFraction, 0)
        XCTAssertEqual(play(&battle, mine, beats: 5), [.appeared])
        XCTAssertEqual(battle.progress.killsInFloor, 1)
        XCTAssertEqual(battle.healthFraction, 1)
        // 上一劍還有一拍才收，收完才出下一劍，所以一劍一劍的間隔不變
        XCTAssertEqual(play(&battle, mine, beats: 1), [])
        XCTAssertEqual(play(&battle, mine, beats: 1), [.swung])
    }

    func test十隻之後出關主打贏進下一層() {
        let mine = force(1000)
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        while !battle.target.isBoss {
            _ = play(&battle, mine, beats: 1)
        }
        XCTAssertTrue(battle.isBossEntering)
        XCTAssertNil(battle.target.weakness)
        let events = play(&battle, mine, beats: 21)
        XCTAssertTrue(events.contains(where: isWin))
        XCTAssertEqual(battle.progress.floor, 1)
        XCTAssertEqual(battle.progress.stones, 40)
    }

    func test剛好夠的傷害三十秒不管從哪一拍開始都打得贏() {
        let levels: [MoveGroup: Int] = [.legs: 10, .push: 7, .pull: 5, .home: 3]
        let enough = force(200, levels)
        XCTAssertEqual(enough.damagePerSecond(against: nil), 250, accuracy: 0.001)
        XCTAssertTrue(enough.canBeatBoss(floorIndex: 10))
        // 先打幾拍小怪再叫關主，四招從不同的相位開始，結果都要一樣
        for start in 0..<14 {
            var early = TowerProgress()
            early.zone = 1
            var battle = TowerBattle(progress: early, force: enough)
            _ = play(&battle, enough, beats: start)
            _ = battle.callBoss()
            let beats = TowerTables.entranceBeats + TowerTables.bossBeats
            let events = play(&battle, enough, beats: beats)
            XCTAssertTrue(events.contains(where: isWin))
        }
        // 揮一劍 0.7 秒，除不盡 30 秒，打得贏的照樣要贏
        let uneven = TowerSwing(frameMilliseconds: [300, 400], hitFrame: 1)
        var odd = TowerBattle(progress: atBoss(zone: 1), force: enough)
        let whole = TowerTables.entranceBeats + TowerTables.bossBeats
        let oddEvents = play(&odd, enough, beats: whole, swing: uneven)
        XCTAssertTrue(oddEvents.contains(where: isWin))
    }

    func test差一點點時間到就跑掉什麼都不扣() {
        let levels: [MoveGroup: Int] = [.legs: 10, .push: 7, .pull: 5, .home: 3]
        let short = force(199, levels)
        XCTAssertFalse(short.canBeatBoss(floorIndex: 10))
        var battle = TowerBattle(progress: atBoss(zone: 1), force: short)
        let beats = TowerTables.entranceBeats + TowerTables.bossBeats
        let events = play(&battle, short, beats: beats)
        XCTAssertTrue(events.contains(where: isLoss))
        XCTAssertFalse(battle.target.isBoss)
        XCTAssertTrue(battle.progress.hasLostToBoss)
        XCTAssertEqual(battle.progress.killsInFloor, 0)
    }

    func test輸過之後要按才再打() {
        let weak = force(100)
        var progress = TowerProgress()
        progress.zone = 1
        progress.hasLostToBoss = true
        progress.killsInFloor = 9
        var battle = TowerBattle(progress: progress, force: weak)
        while battle.progress.killsInFloor == 9 {
            _ = play(&battle, weak, beats: 1)
        }
        XCTAssertEqual(battle.progress.killsInFloor, 0)
        _ = play(&battle, weak, beats: TowerTables.respawnBeats)
        XCTAssertFalse(battle.target.isBoss)
        XCTAssertEqual(battle.callBoss(), [.appeared])
        XCTAssertTrue(battle.target.isBoss)
        XCTAssertEqual(battle.callBoss(), [])
    }

    func test點妖怪多打一下停著的時候沒用() {
        let mine = force(100)
        var progress = TowerProgress()
        progress.zone = 1
        var battle = TowerBattle(progress: progress, force: mine)
        let full = battle.health
        XCTAssertEqual(battle.tap(force: mine), [.strike(damage: 10, isTap: true)])
        XCTAssertEqual(battle.health, full - 10, accuracy: 0.001)
        var boss = TowerBattle(progress: atBoss(zone: 1), force: mine)
        XCTAssertEqual(boss.tap(force: mine), [])
    }

    func test打到一半升招式不動戰況() {
        let mine = force(100)
        var battle = TowerBattle(progress: atBoss(zone: 1), force: mine)
        _ = play(&battle, mine, beats: 50)
        let health = battle.health
        var spent = battle.progress
        spent.stones = 5
        spent.skillLevels = ["腿": 4]
        battle.adoptSpending(from: spent)
        XCTAssertEqual(battle.health, health)
        XCTAssertEqual(battle.progress.stones, 5)
        XCTAssertEqual(battle.progress.boughtLevel(.legs), 4)
    }

    func test開著看跟離線算的進度差不多() {
        let power = TowerPower(points: 300, trainDays: 0, stageByGroup: [.legs: 2, .push: 1])
        let mine = TowerForce(power: power, progress: TowerProgress())
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        _ = play(&battle, mine, beats: 36_000)
        var away = TowerProgress()
        away.lastSettledAt = 0
        let settled = TowerEngine.settle(away, power: power, now: 3600).progress
        XCTAssertEqual(battle.progress.floorIndex, settled.floorIndex)
        XCTAssertEqual(Double(battle.progress.stones), Double(settled.stones), accuracy: 400)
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
