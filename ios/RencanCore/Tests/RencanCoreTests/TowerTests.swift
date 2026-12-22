import XCTest

@testable import RencanCore

// 妖怪廚房（2026-12-22）：表、每秒傷害、離線整批結算、舊存檔。全部是假資料。

private let startTime: Double = 1_000_000
private let hour = TowerTables.secondsPerHour

private func power(_ points: Int, trainDays: Int = 0) -> TowerPower {
    TowerPower(points: points, trainDays: trainDays)
}

private func started(zone: Int = 0, floor: Int = 0) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.floor = floor
    progress.lastSettledAt = startTime
    return progress
}

private func settle(
    _ progress: TowerProgress, _ power: TowerPower, seconds: Double
) -> TowerSettlement {
    TowerEngine.settle(progress, power: power, now: startTime + seconds)
}

final class TowerTablesTests: XCTestCase {
    func test六區各三種小怪代號不重複() {
        XCTAssertEqual(TowerTables.zones.count, 6)
        let codes = TowerTables.zones.flatMap { $0.monsters.map(\.code) + [$0.bossCode] }
        XCTAssertEqual(codes.count, 24)
        XCTAssertEqual(Set(codes).count, 24)
    }

    func test小怪的血一層比一層厚() {
        let needs = (0..<130).map { TowerTables.requiredDamage(floorIndex: $0) }
        for (lower, higher) in zip(needs, needs.dropFirst()) {
            XCTAssertLessThan(lower, higher)
        }
        XCTAssertEqual(needs[0], 10, accuracy: 0.001)
        XCTAssertEqual(needs[10], 250, accuracy: 0.001)
        XCTAssertEqual(needs[60], 4800, accuracy: 0.001)
        XCTAssertEqual(needs[61], 4896, accuracy: 0.001)
    }

    func test小怪的血照戰力封頂() {
        XCTAssertEqual(TowerTables.monsterHealth(floorIndex: 10, attack: 9000), 1625)
        XCTAssertEqual(TowerTables.monsterHealth(floorIndex: 10, attack: 100), 1200)
        XCTAssertEqual(TowerTables.monsterHealth(floorIndex: 10, attack: 0), 120)
    }

    func test關主的弱點一層換一排() {
        let row = (0..<5).map { TowerTables.bossWeakness(floorIndex: $0) }
        XCTAssertEqual(row, [.pull, .legs, .push, .home, .pull])
    }

    func test升招式退多少靈石() {
        XCTAssertEqual(TowerTables.upgradeRefund(level: 1), 0)
        XCTAssertEqual(TowerTables.upgradeRefund(level: 3), 360)
        XCTAssertEqual(TowerTables.upgradeRefund(level: -5), 0)
        XCTAssertEqual(
            TowerTables.upgradeRefund(level: 999), TowerTables.upgradeRefund(level: 50)
        )
    }

    func test離線上限從八小時加到二十四() {
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 0), 8)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 92), 17)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 999), 24)
    }

    func test擺設由便宜到貴() {
        let prices = TowerTables.decor.map(\.price)
        XCTAssertEqual(prices.count, 10)
        XCTAssertEqual(prices, prices.sorted())
    }
}

final class TowerForceTests: XCTestCase {
    func test每秒傷害就是戰力() {
        let force = TowerForce(attack: 1000)
        XCTAssertEqual(force.damagePerSecond, 1000, accuracy: 0.001)
        XCTAssertEqual(force.strike(.standard), 1200, accuracy: 0.001)
        XCTAssertEqual(force.tap, 100, accuracy: 0.001)
    }

    func test修為零也打得動() {
        XCTAssertEqual(power(0).attack, TowerTables.minimumAttack)
        XCTAssertEqual(TowerForce(power: power(0)).attack, TowerTables.minimumAttack)
    }
}

final class TowerSettleTests: XCTestCase {
    func test第一次只記下時間() {
        let result = TowerEngine.settle(TowerProgress(), power: power(500), now: startTime)
        XCTAssertEqual(result.progress.lastSettledAt, startTime)
        XCTAssertTrue(result.run.isEmpty)
    }

    func test時鐘往回調不補打() {
        let result = settle(started(), power(500), seconds: -100)
        XCTAssertEqual(result.progress.lastSettledAt, startTime - 100)
        XCTAssertEqual(result.progress.totalKills, 0)
    }

    func test離線只打小怪不打關主() {
        var progress = started(zone: 2)
        progress.stones = 77
        progress.bossCells = 7
        progress.charges = ["dead", "dead"]
        let result = settle(progress, power(300), seconds: hour)
        // 戰力 300 在第三區第一層：血封頂在 12 秒，一小時 300 隻
        XCTAssertEqual(result.run.kills, 300)
        XCTAssertEqual(result.run.stones, 300 * TowerTables.stonesPerKill[2])
        XCTAssertEqual(result.progress.stones, 77 + result.run.stones)
        XCTAssertEqual(result.run.floorsCleared, 0)
        XCTAssertEqual(result.progress.floorIndex, 20)
        XCTAssertTrue(result.progress.isBossReady)
        XCTAssertEqual(result.progress.bossCells, 7)
        XCTAssertEqual(result.progress.charges, ["dead", "dead"])
        XCTAssertEqual(result.progress.seenCodes, ["m31", "m32", "m33"])
    }

    func test時間不夠打倒一隻什麼都沒有() {
        let result = settle(started(zone: 2), power(300), seconds: 11)
        XCTAssertTrue(result.run.isEmpty)
        XCTAssertEqual(result.progress.killsInFloor, 0)
    }

    func test離開再久最多算到上限() {
        let result = settle(started(zone: 3), power(300, trainDays: 25), seconds: hour * 100)
        XCTAssertEqual(result.run.foughtSeconds, hour * 10, accuracy: 0.001)
        XCTAssertEqual(result.run.awaySeconds, hour * 100, accuracy: 0.001)
        let capped = settle(started(zone: 3), power(300, trainDays: 25), seconds: hour * 10)
        XCTAssertEqual(result.run.kills, capped.run.kills)
    }

    func test壞掉的數字不會當掉() {
        var progress = started(zone: 99, floor: -4)
        progress.round = 1_000_000
        progress.killsInFloor = 500
        progress.stones = Int.max
        progress.totalKills = Int.max
        progress.bossCells = -3
        progress.charges = ["dead", "sword"]
        progress.bossHits = ["dead": 99, "sword": 1]
        progress.granted = ["2026-03-10": ["dead": Int.max], "壞日期": ["sword": 2]]
        let result = settle(progress, power(300), seconds: hour)
        XCTAssertEqual(result.progress.zone, 5)
        XCTAssertGreaterThan(result.progress.stones, 0)
        XCTAssertEqual(result.progress.bossCells, 1)
        XCTAssertEqual(result.progress.charges, ["dead"])
        XCTAssertEqual(result.progress.bossHits, ["dead": 20])
        XCTAssertEqual(result.progress.granted["2026-03-10"], ["dead": 12])
        progress.bossCells = 500
        XCTAssertEqual(progress.sanitized().bossCells, 20)
        progress.charges = Array(repeating: "dead", count: 5000)
        XCTAssertEqual(progress.sanitized().chargeTotal, 999)
        XCTAssertEqual(settle(progress, power(300), seconds: .nan).run.kills, 0)
    }

    func test兩段成果加得起來() {
        var first = TowerRun()
        first.kills = 3
        first.newCodes = ["m11"]
        var second = TowerRun()
        second.kills = 4
        second.newCodes = ["m11", "m12"]
        let sum = first.merged(with: second)
        XCTAssertEqual(sum.kills, 7)
        XCTAssertEqual(sum.newCodes, ["m11", "m12"])
    }
}

final class TowerSaveTests: XCTestCase {
    /// TestFlight 1.2（55）存下來的樣子：慢速爬塔的欄位，沒有輪數與招式等級。
    private let oldSave = """
        {"zone":3,"floor":7,"killsInFloor":5,"damage":120.5,"isFightingBoss":false,
        "roamKills":31,"defeatedBosses":3,"stones":2600,"totalKills":412,"seenCodes":["m11","b1"],
        "ownedDecor":["d01","d02"],"lastSettledAt":1000000}
        """

    func test舊存檔的靈石擺設圖鑑和區都在() throws {
        let data = Data(oldSave.utf8)
        let progress = try JSONDecoder().decode(TowerProgress.self, from: data)
        XCTAssertEqual(progress.zone, 3)
        XCTAssertEqual(progress.stones, 2600)
        XCTAssertEqual(progress.totalKills, 412)
        XCTAssertEqual(progress.seenCodes, ["m11", "b1"])
        XCTAssertEqual(progress.ownedDecor, ["d01", "d02"])
        XCTAssertEqual(progress.lastSettledAt, 1_000_000)
        XCTAssertEqual(progress.round, 0)
        XCTAssertEqual(progress.floor, 0)
        XCTAssertEqual(progress.killsInFloor, 0)
        XCTAssertEqual(progress.bossCells, 20)
        XCTAssertEqual(progress.charges, [])
    }

    func test舊存檔接著打靈石不會變少進度往前走() throws {
        let old = try JSONDecoder().decode(TowerProgress.self, from: Data(oldSave.utf8))
        let power = TowerPower(points: 3000, trainDays: 40)
        let hours: Double = 9 * 3600
        let settled = TowerEngine.settle(old, power: power, now: 1_000_000 + hours)
        XCTAssertGreaterThan(settled.run.kills, 0)
        XCTAssertEqual(settled.progress.stones, 2600 + settled.run.stones)
        XCTAssertEqual(settled.progress.totalKills, 412 + settled.run.kills)
        XCTAssertGreaterThanOrEqual(settled.progress.floorIndex, old.floorIndex)
        XCTAssertEqual(settled.progress.ownedDecor, ["d01", "d02"])
        // 存成新的樣子再讀，什麼都沒掉
        let data = try JSONEncoder().encode(settled.progress)
        let back = try JSONDecoder().decode(TowerProgress.self, from: data)
        XCTAssertEqual(back, settled.progress)
    }

    func test舊存檔六區都打完的停在第六區接著打() throws {
        let done = """
            {"zone":5,"floor":10,"killsInFloor":0,"damage":0,"isFightingBoss":false,
            "roamKills":900,"defeatedBosses":6,"stones":50000,"totalKills":2000,"seenCodes":[],
            "ownedDecor":[]}
            """
        let progress = try JSONDecoder().decode(TowerProgress.self, from: Data(done.utf8))
        XCTAssertEqual(progress.zone, 5)
        XCTAssertEqual(progress.floor, 0)
        XCTAssertEqual(progress.stones, 50_000)
        XCTAssertNil(progress.lastSettledAt)
        let force = TowerForce(attack: 100)
        XCTAssertFalse(TowerBattle(progress: progress, force: force).target.isBoss)
    }

    /// TestFlight 1.2（56）存下來的樣子：有輪數與招式等級，沒有大招。
    private let upgradeSave = """
        {"round":0,"zone":2,"floor":6,"killsInFloor":4,"hasLostToBoss":true,"stones":500,
        "totalKills":3210,"seenCodes":["m11","b1"],"ownedDecor":["d01"],
        "skillLevels":{"腿":12,"居家":3},"lastSettledAt":1000000}
        """

    func test升招式花掉的靈石退回來只退一次() throws {
        let data = Data(upgradeSave.utf8)
        let progress = try JSONDecoder().decode(TowerProgress.self, from: data)
        XCTAssertEqual(progress.floorIndex, 26)
        XCTAssertEqual(progress.killsInFloor, 4)
        XCTAssertEqual(progress.totalKills, 3210)
        XCTAssertEqual(progress.seenCodes, ["m11", "b1"])
        XCTAssertEqual(progress.ownedDecor, ["d01"])
        XCTAssertEqual(progress.lastSettledAt, 1_000_000)
        XCTAssertEqual(progress.bossCells, 20)
        // 腿升到 12 級花 174240，居家升到 3 級花 360
        XCTAssertEqual(progress.stones, 500 + 174_240 + 360)
        let saved = try JSONEncoder().encode(progress)
        let back = try JSONDecoder().decode(TowerProgress.self, from: saved)
        XCTAssertEqual(back, progress)
    }

    func test舊存檔的離譜數字不會加到爆掉() throws {
        let broken = """
            {"round":0,"stones":9223372036854775807,"skillLevels":{"腿":9223372036854775807}}
            """
        let progress = try JSONDecoder().decode(TowerProgress.self, from: Data(broken.utf8))
        XCTAssertGreaterThan(progress.stones, 0)
    }

    func test新存檔存了讀回來一樣() throws {
        var progress = started(zone: 2, floor: 6)
        progress.round = 1
        progress.killsInFloor = 4
        progress.bossCells = 9
        progress.charges = ["squat", "plank"]
        progress.bossHits = ["bench": 3]
        progress.granted = ["2026-03-10": ["squat": 5]]
        let data = try JSONEncoder().encode(progress)
        let back = try JSONDecoder().decode(TowerProgress.self, from: data)
        XCTAssertEqual(back, progress)
    }

    func test舊的閉關成果少欄位也讀得出來() throws {
        let old = """
            {"awaySeconds":3600,"foughtSeconds":3600,"kills":9,"stones":20,"floorsCleared":1,
            "defeatedBossZones":[],"newCodes":["m12"]}
            """
        let run = try JSONDecoder().decode(TowerRun.self, from: Data(old.utf8))
        XCTAssertEqual(run.kills, 9)
        XCTAssertEqual(run.newCodes, ["m12"])
    }
}
