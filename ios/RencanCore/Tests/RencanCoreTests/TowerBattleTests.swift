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

private func play(_ battle: inout TowerBattle, _ force: TowerForce, beats: Int) -> [TowerEvent] {
    var events: [TowerEvent] = []
    for _ in 0..<beats {
        events += battle.advance(force: force)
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
    func test每拍普攻冷卻到了自動放招() {
        let mine = force(100, [.legs: 10])
        var progress = TowerProgress()
        progress.zone = 3
        var battle = TowerBattle(progress: progress, force: mine)
        let events = play(&battle, mine, beats: 6)
        let strikes = events.filter { $0 == .strike(damage: 50, isTap: false) }
        XCTAssertEqual(strikes.count, 6)
        let target = battle.target
        let damage = mine.skillDamage(.legs, against: target.weakness)
        XCTAssertEqual(events.last, .skill(.legs, damage: damage))
        XCTAssertEqual(battle.health, target.maximumHealth - 300 - damage, accuracy: 0.001)
    }

    func test打倒一隻停一拍再換下一隻() {
        let mine = force(1000)
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        XCTAssertEqual(battle.advance(force: mine).last, .defeated(stones: 2))
        XCTAssertEqual(battle.healthFraction, 0)
        XCTAssertEqual(battle.advance(force: mine), [.appeared])
        XCTAssertEqual(battle.progress.killsInFloor, 1)
        XCTAssertEqual(battle.healthFraction, 1)
    }

    func test十隻之後出關主打贏進下一層() {
        let mine = force(1000)
        var battle = TowerBattle(progress: TowerProgress(), force: mine)
        _ = play(&battle, mine, beats: 20)
        XCTAssertTrue(battle.target.isBoss)
        XCTAssertTrue(battle.isBossEntering)
        XCTAssertNil(battle.target.weakness)
        let events = play(&battle, mine, beats: 5)
        XCTAssertTrue(events.contains(where: isWin))
        XCTAssertEqual(battle.progress.floor, 1)
        XCTAssertEqual(battle.progress.stones, 40)
    }

    func test剛好夠的傷害三十秒打得贏差一點就跑掉() {
        let levels: [MoveGroup: Int] = [.legs: 10, .push: 7, .pull: 5, .home: 3]
        let enough = force(200, levels)
        XCTAssertEqual(enough.damagePerSecond(against: nil), 250, accuracy: 0.001)
        XCTAssertTrue(enough.canBeatBoss(floorIndex: 10))
        // 先打幾拍小怪再叫關主，四招從不同的相位開始，結果都要一樣
        for start in 0..<7 {
            var early = TowerProgress()
            early.zone = 1
            var battle = TowerBattle(progress: early, force: enough)
            _ = play(&battle, enough, beats: start)
            _ = battle.callBoss()
            let beats = TowerTables.entranceBeats + TowerTables.bossBeats
            let events = play(&battle, enough, beats: beats)
            XCTAssertTrue(events.contains(where: isWin))
        }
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
            _ = battle.advance(force: weak)
        }
        XCTAssertEqual(battle.progress.killsInFloor, 0)
        _ = battle.advance(force: weak)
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
        _ = play(&battle, mine, beats: 10)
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
        _ = play(&battle, mine, beats: 7200)
        var away = TowerProgress()
        away.lastSettledAt = 0
        let settled = TowerEngine.settle(away, power: power, now: 3600).progress
        XCTAssertEqual(battle.progress.floorIndex, settled.floorIndex)
        XCTAssertEqual(Double(battle.progress.stones), Double(settled.stones), accuracy: 300)
    }
}

final class TowerSwingTests: XCTestCase {
    func test動畫比一拍長就隔幾拍揮一次() {
        let short = TowerSwing(frameCount: 6, framesPerSecond: 12, hitFrame: 2)
        XCTAssertEqual(short.beatsPerSwing, 1)
        let long = TowerSwing(frameCount: 10, framesPerSecond: 12, hitFrame: 4)
        XCTAssertEqual(long.beatsPerSwing, 2)
        XCTAssertEqual(long.hitSeconds, 0.333, accuracy: 0.001)
    }

    func test只播一次播完沒有格循環一直輪() {
        let swing = TowerSwing(frameCount: 10, framesPerSecond: 10, hitFrame: 4)
        XCTAssertEqual(swing.frame(at: 0, loops: false), 0)
        XCTAssertEqual(swing.frame(at: 0.45, loops: false), 4)
        XCTAssertNil(swing.frame(at: 1.2, loops: false))
        XCTAssertEqual(swing.frame(at: 1.25, loops: true), 2)
        XCTAssertNil(swing.frame(at: -1, loops: false))
    }

    func test離譜的數字夾回來() {
        let odd = TowerSwing(frameCount: 0, framesPerSecond: 0, hitFrame: 99)
        XCTAssertEqual(odd.frameCount, 1)
        XCTAssertEqual(odd.hitFrame, 0)
        XCTAssertEqual(odd.frame(at: .nan, loops: true), 0)
    }
}
