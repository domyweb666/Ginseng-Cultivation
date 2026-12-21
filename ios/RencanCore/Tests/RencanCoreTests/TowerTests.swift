import XCTest

@testable import RencanCore

// 妖怪廚房（放置打怪，2026-12-22）：表、每秒傷害、離線整批結算、舊存檔。全部是假資料。

private let startTime: Double = 1_000_000
private let hour = TowerTables.secondsPerHour

private func power(
    _ points: Int, trainDays: Int = 0, stages: [MoveGroup: Int] = [:]
) -> TowerPower {
    TowerPower(points: points, trainDays: trainDays, stageByGroup: stages)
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

    func test關主要的每秒傷害一層比一層高() {
        let needs = (0..<130).map { TowerTables.requiredDamage(floorIndex: $0) }
        for (lower, higher) in zip(needs, needs.dropFirst()) {
            XCTAssertLessThan(lower, higher)
        }
        XCTAssertEqual(needs[0], 10, accuracy: 0.001)
        XCTAssertEqual(needs[10], 250, accuracy: 0.001)
        XCTAssertEqual(needs[60], 4800, accuracy: 0.001)
        XCTAssertEqual(needs[61], 4896, accuracy: 0.001)
    }

    func test血量從每秒傷害換算() {
        XCTAssertEqual(TowerTables.monsterHealth(floorIndex: 10), 1625, accuracy: 0.001)
        XCTAssertEqual(TowerTables.bossHealth(floorIndex: 10), 7500, accuracy: 0.001)
    }

    func test四招的冷卻都除得盡關主限時() {
        for group in MoveGroup.allCases {
            let beats = TowerTables.cooldownBeats[group] ?? 0
            XCTAssertGreaterThan(beats, 0)
            XCTAssertEqual(TowerTables.bossBeats % beats, 0)
        }
    }

    func test升級價遞增上限看階數() {
        XCTAssertEqual(TowerTables.upgradeCost(level: 1), 40)
        XCTAssertEqual(TowerTables.upgradeCost(level: 10), 40_000)
        XCTAssertEqual(TowerTables.levelCap(stage: 0), 1)
        XCTAssertEqual(TowerTables.levelCap(stage: 1), 10)
        XCTAssertEqual(TowerTables.levelCap(stage: 5), 50)
        XCTAssertEqual(TowerTables.highestLevel, 50)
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
    func test戰力就是修為再加四招() {
        let force = TowerForce(attack: 1000, levels: [.legs: 20, .push: 10])
        XCTAssertEqual(force.damagePerSecond(against: nil), 1300, accuracy: 0.001)
        XCTAssertEqual(force.damagePerSecond(against: .legs), 1500, accuracy: 0.001)
        XCTAssertEqual(force.damagePerSecond(against: .home), 1300, accuracy: 0.001)
        XCTAssertEqual(force.strike(.standard), 1200, accuracy: 0.001)
        XCTAssertEqual(force.tap, 100, accuracy: 0.001)
    }

    func test一招傷害是戰力乘等級乘冷卻() {
        let force = TowerForce(attack: 1000, levels: [.pull: 10])
        XCTAssertEqual(force.skillDamage(.pull, against: nil), 600, accuracy: 0.001)
        XCTAssertEqual(force.skillDamage(.pull, against: .pull), 1200, accuracy: 0.001)
        XCTAssertEqual(force.skillDamage(.legs, against: nil), 0, accuracy: 0.001)
    }

    func test修為零也打得動() {
        XCTAssertEqual(power(0).attack, TowerTables.minimumAttack)
    }

    func test練過就有一級沒練過沒有() {
        let force = TowerForce(power: power(100, stages: [.legs: 0]), progress: TowerProgress())
        XCTAssertEqual(force.levels[.legs], 1)
        XCTAssertNil(force.levels[.push])
    }

    func test階數上限變低級數夾住但不扣() {
        var progress = TowerProgress()
        progress.skillLevels["腿"] = 28
        let low = TowerForce(power: power(100, stages: [.legs: 2]), progress: progress)
        XCTAssertEqual(low.levels[.legs], 20)
        let back = TowerForce(power: power(100, stages: [.legs: 3]), progress: progress)
        XCTAssertEqual(back.levels[.legs], 28)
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

    func test打得贏就一直往上過層() {
        let result = settle(started(), power(200), seconds: hour)
        XCTAssertGreaterThan(result.run.floorsCleared, 5)
        XCTAssertEqual(result.progress.floorIndex, result.run.floorsCleared)
        XCTAssertGreaterThanOrEqual(result.run.kills, result.run.floorsCleared * 10)
    }

    func test打不贏留在原層賺靈石什麼都不扣() {
        var progress = started(zone: 2)
        progress.stones = 77
        let result = settle(progress, power(300), seconds: hour)
        XCTAssertEqual(result.progress.zone, 2)
        XCTAssertEqual(result.progress.floor, 0)
        XCTAssertTrue(result.progress.hasLostToBoss)
        XCTAssertEqual(result.run.floorsCleared, 0)
        XCTAssertGreaterThan(result.run.kills, 100)
        XCTAssertEqual(result.progress.stones, 77 + result.run.stones)
        XCTAssertEqual(result.run.stones, result.run.kills * 4)
    }

    func test輸過之後變強會自己再打關主() {
        var progress = started(zone: 1)
        progress.hasLostToBoss = true
        let weak = settle(progress, power(200), seconds: hour)
        XCTAssertEqual(weak.run.floorsCleared, 0)
        let strong = settle(progress, power(280), seconds: hour)
        XCTAssertGreaterThan(strong.run.floorsCleared, 0)
        XCTAssertGreaterThan(strong.progress.floorIndex, 10)
    }

    func test離開再久最多算到上限() {
        let result = settle(started(zone: 3), power(300, trainDays: 25), seconds: hour * 100)
        XCTAssertEqual(result.run.foughtSeconds, hour * 10, accuracy: 0.001)
        XCTAssertEqual(result.run.awaySeconds, hour * 100, accuracy: 0.001)
        let capped = settle(started(zone: 3), power(300, trainDays: 25), seconds: hour * 10)
        XCTAssertEqual(result.run.kills, capped.run.kills)
    }

    func test整批算的隻數跟一隻一隻算差不多() {
        var progress = started(zone: 2)
        progress.hasLostToBoss = true
        let force = TowerForce(power: power(300), progress: progress)
        let each = TowerEngine.killSeconds(
            TowerEngine.monster(of: progress), progress: progress, force: force
        )
        let result = settle(progress, power(300), seconds: hour * 8)
        let expected = hour * 8 / each
        XCTAssertEqual(Double(result.run.kills), expected, accuracy: 2)
    }

    func test六區打完接第二輪() {
        let result = settle(started(zone: 5, floor: 9), power(9000), seconds: 300)
        XCTAssertEqual(result.progress.round, 1)
        XCTAssertEqual(result.progress.zone, 0)
        XCTAssertGreaterThanOrEqual(result.progress.floorIndex, 60)
        XCTAssertTrue(result.progress.seenCodes.contains("b6"))
    }

    func test壞掉的數字不會當掉() {
        var progress = started(zone: 99, floor: -4)
        progress.round = 1_000_000
        progress.killsInFloor = 500
        progress.stones = -9
        let result = settle(progress, power(300), seconds: hour)
        XCTAssertEqual(result.progress.zone, 5)
        XCTAssertGreaterThanOrEqual(result.progress.stones, 0)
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
        XCTAssertEqual(progress.boughtLevel(.legs), 1)
    }

    func test舊存檔接著打靈石不會變少進度往前走() throws {
        let old = try JSONDecoder().decode(TowerProgress.self, from: Data(oldSave.utf8))
        let power = TowerPower(points: 3000, trainDays: 40, stageByGroup: [.legs: 2, .push: 1])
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
        let force = TowerForce(attack: 100, levels: [:])
        XCTAssertFalse(TowerBattle(progress: progress, force: force).target.isBoss)
    }

    func test新存檔存了讀回來一樣() throws {
        var progress = started(zone: 2, floor: 6)
        progress.round = 1
        progress.killsInFloor = 4
        progress.hasLostToBoss = true
        progress.skillLevels = ["腿": 12, "居家": 3]
        let data = try JSONEncoder().encode(progress)
        let back = try JSONDecoder().decode(TowerProgress.self, from: data)
        XCTAssertEqual(back, progress)
        XCTAssertEqual(back.boughtLevel(.home), 3)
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
