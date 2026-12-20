import XCTest

@testable import RencanCore

// 妖怪廚房的結算（Tower.swift、TowerTables.swift，2026-12-20）。
// 第 1 區：入場攻擊算 10，一隻小怪 10 × 2700 ÷ 5 = 5400 血；攻擊 10、沒帶對招時一隻 540 秒、一層 2700 秒。
// 第 1 區關主要修為 60，血 60 × 600 = 36000；攻擊 60 打 600 秒。
// 修煉 0 天的閉關上限是 8 小時 = 28800 秒。

private func power(
    _ points: Int, sectRank: Int = 0, trainDays: Int = 0, levels: [MoveGroup: Int] = [:]
) -> TowerPower {
    TowerPower(points: points, sectRank: sectRank, trainDays: trainDays, levelByGroup: levels)
}

/// 從第 0 秒開始算的進度。
private func started(_ change: (inout TowerProgress) -> Void = { _ in }) -> TowerProgress {
    var progress = TowerProgress()
    progress.lastSettledAt = 0
    change(&progress)
    return progress
}

private func settle(
    _ progress: TowerProgress, _ power: TowerPower, at now: Double
) -> TowerSettlement {
    TowerEngine.settle(progress, power: power, now: now)
}

final class TowerTablesTests: XCTestCase {
    func test六區各三種小怪代號不重複() {
        XCTAssertEqual(TowerTables.zoneCount, 6)
        let monsters = TowerTables.zones.flatMap(\.monsters)
        XCTAssertEqual(monsters.count, 18)
        XCTAssertEqual(Set(monsters.map(\.code)).count, 18)
        XCTAssertEqual(Set(TowerTables.zones.map(\.bossCode)).count, 6)
        XCTAssertEqual(TowerTables.zones.map(\.index), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(TowerTables.stonesPerKill.count, TowerTables.zoneCount)
    }

    func test四排弱點在六區裡各出現四到五次() {
        let weaknesses = TowerTables.zones.flatMap(\.monsters).map(\.weakness)
        for group in MoveGroup.allCases {
            let count = weaknesses.filter { $0 == group }.count
            XCTAssertTrue((4...5).contains(count), "\(group.rawValue) 出現 \(count) 次")
        }
    }

    func test關主門檻就是下一期的修為門檻() {
        let gates = (0..<TowerTables.zoneCount).map { TowerTables.gatePoints(zone: $0) }
        XCTAssertEqual(gates, [60, 300, 800, 1200, 1700, 2300])
        XCTAssertEqual(gates, Array(Tables.stageThresholds[1...6]))
    }

    func test攻擊剛到入場門檻沒帶對招時一層四十五分鐘() {
        for zone in 1..<TowerTables.zoneCount {
            let attack = Double(Tables.stageThresholds[zone])
            let floorHealth = TowerTables.monsterHealth(zone: zone) * 5
            XCTAssertEqual(floorHealth / attack, 2700, accuracy: 1e-6)
        }
        XCTAssertEqual(TowerTables.monsterHealth(zone: 0), 5400)
        XCTAssertEqual(TowerTables.bossHealth(zone: 0), 36000)
    }

    func test閉關上限八小時起每十個修煉日加一小時最多二十四() {
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 0), 8)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 9), 8)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 10), 9)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 159), 23)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 160), 24)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: 5000), 24)
        XCTAssertEqual(TowerTables.seclusionHours(trainDays: -3), 8)
    }

    func test十件擺設由便宜到貴代號不重複() {
        let prices = TowerTables.decor.map(\.price)
        XCTAssertEqual(prices.count, 10)
        XCTAssertEqual(prices, prices.sorted())
        XCTAssertEqual(prices.first, 300)
        XCTAssertEqual(prices.last, 16_000)
        XCTAssertEqual(TowerTables.decor.first?.code, "d01")
        XCTAssertEqual(TowerTables.decor.last?.code, "d10")
        XCTAssertEqual(Set(TowerTables.decor.map(\.code)).count, 10)
    }
}

final class TowerSettleTests: XCTestCase {
    func test第一次結算只記下時間不打怪() {
        let result = settle(TowerProgress(), power(500), at: 1000)
        XCTAssertEqual(result.progress.lastSettledAt, 1000)
        XCTAssertTrue(result.run.isEmpty)
        XCTAssertEqual(result.progress.totalKills, 0)
    }

    func test打倒一隻拿靈石進圖鑑() {
        let result = settle(started(), power(10), at: 540)
        XCTAssertEqual(result.progress.totalKills, 1)
        XCTAssertEqual(result.progress.killsInFloor, 1)
        XCTAssertEqual(result.progress.stones, 2)
        XCTAssertEqual(result.progress.seenCodes, ["m11"])
        XCTAssertEqual(result.run.newCodes, ["m11"])
        XCTAssertEqual(result.run.kills, 1)
        XCTAssertEqual(result.progress.damage, 0)
    }

    func test打不死就把傷害記著下次接著打() {
        let half = settle(started(), power(10), at: 270)
        XCTAssertEqual(half.progress.totalKills, 0)
        XCTAssertEqual(half.progress.damage, 2700, accuracy: 1e-6)
        let done = settle(half.progress, power(10), at: 541)
        XCTAssertEqual(done.progress.totalKills, 1)
    }

    func test五隻清一層下一層換一種小怪() {
        let result = settle(started(), power(10), at: 2700)
        XCTAssertEqual(result.progress.floor, 1)
        XCTAssertEqual(result.progress.killsInFloor, 0)
        XCTAssertEqual(result.run.floorsCleared, 1)
        XCTAssertEqual(TowerEngine.monster(of: result.progress).code, "m12")
    }

    func test閉關一晚清完十層停在關主前歷練() {
        // 28800 秒：十層 27000 秒，剩 1800 秒歷練打 3 隻、第 4 隻打了 180 秒
        let result = settle(started(), power(10), at: 28800)
        let progress = result.progress
        XCTAssertEqual(progress.zone, 0)
        XCTAssertEqual(progress.floor, 10)
        XCTAssertEqual(progress.totalKills, 53)
        XCTAssertEqual(progress.roamKills, 3)
        XCTAssertEqual(progress.stones, 106)
        XCTAssertEqual(progress.damage, 1800, accuracy: 1e-6)
        XCTAssertEqual(progress.defeatedBosses, 0)
        XCTAssertEqual(progress.seenCodes, ["m11", "m12", "m13"])
        XCTAssertEqual(TowerEngine.phase(of: progress, points: 10), .waiting)
    }

    func test離開再久也只算到閉關上限() {
        let night = settle(started(), power(10), at: 28800)
        let week = settle(started(), power(10), at: 7 * 86400)
        XCTAssertEqual(week.progress.totalKills, night.progress.totalKills)
        XCTAssertEqual(week.run.awaySeconds, 7 * 86400)
        XCTAssertEqual(week.run.foughtSeconds, 28800)
        XCTAssertEqual(week.progress.lastSettledAt, 7 * 86400)
    }

    func test修煉天數多閉關上限跟著變長() {
        // 160 天上限 24 小時：十層 27000 秒，剩 59400 秒歷練打 110 隻
        let result = settle(started(), power(10, trainDays: 160), at: 7 * 86400)
        XCTAssertEqual(result.run.foughtSeconds, 86400)
        XCTAssertEqual(result.progress.totalKills, 160)
    }

    func test分好幾次結算跟一次算完一樣() {
        let once = settle(started(), power(10), at: 20000)
        var progress = started()
        var total = TowerRun()
        for step in 1...20 {
            let part = settle(progress, power(10), at: Double(step) * 1000)
            progress = part.progress
            total = total.merged(with: part.run)
        }
        XCTAssertEqual(progress.totalKills, once.progress.totalKills)
        XCTAssertEqual(progress.floor, once.progress.floor)
        XCTAssertEqual(progress.stones, once.progress.stones)
        XCTAssertEqual(progress.damage, once.progress.damage, accuracy: 1e-3)
        XCTAssertEqual(total.kills, once.run.kills)
        XCTAssertEqual(total.newCodes, once.run.newCodes)
        XCTAssertEqual(total.foughtSeconds, 20000, accuracy: 1e-6)
    }

    func test時鐘往回調只重記時間不補打() {
        let result = settle(started { $0.lastSettledAt = 5000 }, power(10), at: 100)
        XCTAssertEqual(result.progress.lastSettledAt, 100)
        XCTAssertTrue(result.run.isEmpty)
    }

    func test時間不是正常數字就原樣還回去() {
        let result = settle(started(), power(10), at: .nan)
        XCTAssertEqual(result.progress.lastSettledAt, 0)
        XCTAssertTrue(result.run.isEmpty)
    }
}

final class TowerBossTests: XCTestCase {
    private func atGate(zone: Int, defeated: Int) -> TowerProgress {
        started { progress in
            progress.zone = zone
            progress.floor = TowerTables.floorsPerZone
            progress.defeatedBosses = defeated
        }
    }

    func test修為不到門檻關主打不開只能歷練() {
        let progress = atGate(zone: 0, defeated: 0)
        XCTAssertEqual(TowerEngine.phase(of: progress, points: 59), .waiting)
        let result = settle(progress, power(59, trainDays: 160), at: 86400)
        XCTAssertEqual(result.progress.zone, 0)
        XCTAssertEqual(result.progress.defeatedBosses, 0)
        XCTAssertTrue(result.run.defeatedBossZones.isEmpty)
    }

    func test修為到了門檻關主十分鐘打完進下一區() {
        let progress = atGate(zone: 0, defeated: 0)
        XCTAssertEqual(TowerEngine.phase(of: progress, points: 60), .boss)
        let result = settle(progress, power(60), at: 600)
        XCTAssertEqual(result.progress.zone, 1)
        XCTAssertEqual(result.progress.floor, 0)
        XCTAssertEqual(result.progress.defeatedBosses, 1)
        XCTAssertEqual(result.progress.stones, 20)
        XCTAssertEqual(result.progress.seenCodes, ["b1"])
        XCTAssertEqual(result.run.defeatedBossZones, [0])
        XCTAssertFalse(result.progress.isFightingBoss)
    }

    func test歷練打到一半修為到了關主從滿血開始() {
        let roaming = settle(atGate(zone: 0, defeated: 0), power(50), at: 100)
        XCTAssertEqual(roaming.progress.damage, 1000, accuracy: 1e-6)
        let fighting = settle(roaming.progress, power(60), at: 400)
        XCTAssertTrue(fighting.progress.isFightingBoss)
        XCTAssertEqual(fighting.progress.damage, 18000, accuracy: 1e-6)
    }

    func test帶什麼招都不影響關主() {
        let strong = power(60, levels: [.legs: 5, .push: 5, .pull: 5, .home: 5])
        let progress = atGate(zone: 0, defeated: 0)
        XCTAssertEqual(TowerEngine.damagePerSecond(progress, power: strong), 60)
    }

    func test最後一區關主打完留在原地歷練() {
        let progress = atGate(zone: 5, defeated: 5)
        let result = settle(progress, power(2300), at: 600)
        XCTAssertEqual(result.progress.zone, 5)
        XCTAssertEqual(result.progress.defeatedBosses, 6)
        XCTAssertTrue(result.progress.isFinished)
        XCTAssertEqual(TowerEngine.phase(of: result.progress, points: 2300), .finished)
        let later = settle(result.progress, power(9000, trainDays: 160), at: 600 + 86400)
        XCTAssertEqual(later.progress.zone, 5)
        XCTAssertEqual(later.progress.defeatedBosses, 6)
        XCTAssertGreaterThan(later.run.kills, 0)
    }

    func test修為一次跳好幾期就一路打過去() {
        // 修為 900：前三區的關主（60、300、800）都打得開，第四區要 1200
        let result = settle(started(), power(900, trainDays: 160), at: 86400)
        XCTAssertEqual(result.progress.zone, 3)
        XCTAssertEqual(result.progress.defeatedBosses, 3)
        XCTAssertEqual(result.run.defeatedBossZones, [0, 1, 2])
    }
}

final class TowerSpeedTests: XCTestCase {
    func test攻擊等於修為最少算十() {
        XCTAssertEqual(power(0).attack, 10)
        XCTAssertEqual(power(7).attack, 10)
        XCTAssertEqual(power(431).attack, 431)
    }

    func test帶對招每一階快一成() {
        let plain = power(10)
        let trained = power(10, levels: [.legs: 3])
        XCTAssertEqual(TowerEngine.damagePerSecond(started(), power: plain), 10)
        XCTAssertEqual(TowerEngine.damagePerSecond(started(), power: trained), 13, accuracy: 1e-9)
        // 第二層的小怪怕推，腿練得再高也沒有加成
        let second = started { $0.floor = 1 }
        XCTAssertEqual(TowerEngine.damagePerSecond(second, power: trained), 10)
    }

    func test同門助戰宗門每一階快百分之四() {
        let elder = power(10, sectRank: 5)
        XCTAssertEqual(TowerEngine.damagePerSecond(started(), power: elder), 12, accuracy: 1e-9)
        XCTAssertEqual(power(10, sectRank: 99).sectRank, 5)
    }

    func test歷練的攻擊只算到這一區的入場門檻() {
        // 第 2 區入場門檻 60。修為 250 還不到關主的 300：歷練照 60 算，清層照 250 算
        let roaming = started { progress in
            progress.zone = 1
            progress.floor = TowerTables.floorsPerZone
            progress.defeatedBosses = 1
        }
        XCTAssertEqual(TowerEngine.damagePerSecond(roaming, power: power(250)), 60)
        let clearing = started { $0.zone = 1 }
        XCTAssertEqual(TowerEngine.damagePerSecond(clearing, power: power(250)), 250)
    }

    func test修為再高歷練一天的靈石也一樣() {
        let roaming = started { progress in
            progress.zone = 5
            progress.floor = TowerTables.floorsPerZone
            progress.defeatedBosses = 6
        }
        let modest = settle(roaming, power(2300, trainDays: 160), at: 86400)
        let mighty = settle(roaming, power(20_000, trainDays: 160), at: 86400)
        XCTAssertEqual(modest.run.stones, mighty.run.stones)
        // 24 小時、一隻 540 秒：160 隻，每隻 10 顆
        XCTAssertEqual(modest.run.stones, 1600)
    }
}

final class TowerSafetyTests: XCTestCase {
    func test壞掉的存檔夾回範圍照樣結算得完() {
        var broken = TowerProgress()
        broken.zone = 99
        broken.floor = -4
        broken.killsInFloor = 500
        broken.damage = .infinity
        broken.stones = -10
        broken.defeatedBosses = 40
        broken.lastSettledAt = 0
        let result = settle(broken, power(100_000, trainDays: 160), at: 86400)
        XCTAssertEqual(result.progress.zone, 5)
        XCTAssertGreaterThanOrEqual(result.progress.stones, 0)
        XCTAssertEqual(result.progress.lastSettledAt, 86400)
    }

    func test進度只會往前() {
        var progress = started()
        var previous = progress
        for hour in 1...200 {
            let points = hour * 15
            let now = Double(hour) * 3600
            progress = settle(progress, power(points, trainDays: hour), at: now).progress
            XCTAssertGreaterThanOrEqual(progress.zone, previous.zone)
            XCTAssertGreaterThanOrEqual(progress.stones, previous.stones)
            XCTAssertGreaterThanOrEqual(progress.totalKills, previous.totalKills)
            XCTAssertGreaterThanOrEqual(progress.defeatedBosses, previous.defeatedBosses)
            previous = progress
        }
        XCTAssertTrue(progress.isFinished)
    }

    func test進度存成JSON讀回來一樣() throws {
        let progress = settle(started(), power(900, trainDays: 160), at: 86400).progress
        let data = try JSONEncoder().encode(progress)
        XCTAssertEqual(try JSONDecoder().decode(TowerProgress.self, from: data), progress)
    }

    func test兩段成果加起來圖鑑不重複() {
        var first = TowerRun()
        first.kills = 2
        first.stones = 4
        first.newCodes = ["m11"]
        var second = TowerRun()
        second.kills = 3
        second.stones = 6
        second.newCodes = ["m11", "m12"]
        second.defeatedBossZones = [0]
        let sum = first.merged(with: second)
        XCTAssertEqual(sum.kills, 5)
        XCTAssertEqual(sum.stones, 10)
        XCTAssertEqual(sum.newCodes, ["m11", "m12"])
        XCTAssertEqual(sum.defeatedBossZones, [0])
        XCTAssertFalse(sum.isEmpty)
        XCTAssertTrue(TowerRun().isEmpty)
    }
}
