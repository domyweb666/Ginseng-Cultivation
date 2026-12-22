import XCTest

@testable import RencanCore

// 關主、擺設的表與舊存檔（2026-12-23 改版）。全部是假資料。

private func decode(_ json: String) throws -> TowerProgress {
    try JSONDecoder().decode(TowerProgress.self, from: Data(json.utf8))
}

private func roundTrip(_ progress: TowerProgress) throws -> TowerProgress {
    try JSONDecoder().decode(TowerProgress.self, from: JSONEncoder().encode(progress))
}

final class TowerTablesTests: XCTestCase {
    func test六區各三種小怪代號不重複() {
        XCTAssertEqual(TowerTables.zones.count, 6)
        let codes = TowerTables.zones.flatMap { $0.monsters.map(\.code) + [$0.bossCode] }
        XCTAssertEqual(codes.count, 24)
        XCTAssertEqual(Set(codes).count, 24)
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

    func test十件擺設代號照順序() {
        let codes = TowerTables.decor.map(\.code)
        XCTAssertEqual(codes.count, 10)
        XCTAssertEqual(codes, codes.sorted())
        XCTAssertEqual(Set(TowerTables.decor.map(\.name)).count, 10)
    }
}

final class TowerSaveTests: XCTestCase {
    /// TestFlight 1.2（55）存下來的樣子：慢速爬塔的欄位，沒有輪數與招式等級。
    private let climbSave = """
        {"zone":3,"floor":7,"killsInFloor":5,"damage":120.5,"isFightingBoss":false,
        "roamKills":31,"defeatedBosses":3,"stones":2600,"totalKills":412,"seenCodes":["m11","b1"],
        "ownedDecor":["d01","d02"],"lastSettledAt":1000000}
        """

    /// TestFlight 1.2（56）存下來的樣子：有輪數與招式等級，沒有大招。
    private let upgradeSave = """
        {"round":0,"zone":2,"floor":6,"killsInFloor":4,"hasLostToBoss":true,"stones":500,
        "totalKills":3210,"seenCodes":["m11","b1"],"ownedDecor":["d01"],
        "skillLevels":{"腿":12,"居家":3},"lastSettledAt":1000000}
        """

    /// TestFlight 1.2（57）存下來的樣子：有大招，還有小怪與結算時間。
    private let chargeSave = """
        {"round":0,"zone":1,"floor":3,"killsInFloor":10,"bossCells":7,"charges":["squat","dead"],
        "bossHits":{"bench":5},"granted":{"2026-03-10":{"squat":4}},"stones":88000,
        "totalKills":905,"seenCodes":["m11","b1","m21"],"ownedDecor":["d01","d02"],
        "lastSettledAt":1000000.5}
        """

    func test第五十五版的靈石擺設圖鑑和區都在() throws {
        let progress = try decode(climbSave)
        XCTAssertEqual(progress.zone, 3)
        XCTAssertEqual(progress.stones, 2600)
        XCTAssertEqual(progress.seenCodes, ["m11", "b1"])
        XCTAssertEqual(progress.ownedDecor, ["d01", "d02"])
        XCTAssertEqual(progress.round, 0)
        XCTAssertEqual(progress.floor, 0)
        XCTAssertEqual(progress.bossCells, 20)
        XCTAssertEqual(progress.charges, [])
        XCTAssertEqual(progress.picked, [])
        // 走過三區，就有菜園土加三種
        XCTAssertEqual(GardenEngine.soilCount(progress), 4)
        XCTAssertEqual(try roundTrip(progress), progress)
    }

    func test第五十五版六區都打完的停在第六區接著打() throws {
        let done = """
            {"zone":5,"floor":10,"killsInFloor":0,"damage":0,"isFightingBoss":false,
            "roamKills":900,"defeatedBosses":6,"stones":50000,"totalKills":2000,"seenCodes":[],
            "ownedDecor":[]}
            """
        let progress = try decode(done)
        XCTAssertEqual(progress.zone, 5)
        XCTAssertEqual(progress.floor, 0)
        XCTAssertEqual(progress.stones, 50_000)
        XCTAssertEqual(TowerBattle(progress: progress).target.code, "b6")
    }

    func test第五十六版升招式花掉的靈石退回來只退一次() throws {
        let progress = try decode(upgradeSave)
        XCTAssertEqual(progress.floorIndex, 26)
        XCTAssertEqual(progress.seenCodes, ["m11", "b1"])
        XCTAssertEqual(progress.ownedDecor, ["d01"])
        XCTAssertEqual(progress.bossCells, 20)
        XCTAssertEqual(GardenEngine.soilCount(progress), 4)
        // 腿升到 12 級花 174240，居家升到 3 級花 360
        XCTAssertEqual(progress.stones, 500 + 174_240 + 360)
        XCTAssertEqual(try roundTrip(progress), progress)
    }

    func test第五十七版的大招區關主血擺設靈石都在() throws {
        let progress = try decode(chargeSave)
        XCTAssertEqual(progress.floorIndex, 13)
        XCTAssertEqual(progress.bossCells, 7)
        XCTAssertEqual(progress.charges, ["squat", "dead"])
        XCTAssertEqual(progress.bossHits, ["bench": 5])
        XCTAssertEqual(progress.granted, ["2026-03-10": ["squat": 4]])
        XCTAssertEqual(progress.stones, 88_000)
        XCTAssertEqual(progress.seenCodes, ["m11", "b1", "m21"])
        XCTAssertEqual(progress.ownedDecor, ["d01", "d02"])
        XCTAssertEqual(progress.picked, [])
        XCTAssertEqual(progress.soilChoices, [:])
        XCTAssertEqual(GardenEngine.soilCount(progress), 3)
        XCTAssertEqual(try roundTrip(progress), progress)
        // 開戰場不會動到什麼
        XCTAssertEqual(TowerBattle(progress: progress).progress, progress)
    }

    func test舊存檔的離譜數字不會加到爆掉() throws {
        let broken = """
            {"round":0,"stones":9223372036854775807,"skillLevels":{"腿":9223372036854775807}}
            """
        XCTAssertGreaterThan(try decode(broken).stones, 0)
    }

    func test新存檔存了讀回來一樣() throws {
        var progress = TowerProgress()
        progress.round = 1
        progress.zone = 2
        progress.floor = 6
        progress.bossCells = 9
        progress.charges = ["squat", "plank"]
        progress.bossHits = ["bench": 3]
        progress.granted = ["2026-03-10": ["squat": 5]]
        let plain = GardenSprout(day: "2026-03-09", group: .home, slot: 2, soil: 3, face: 1)
        let sneaky = GardenSprout(
            day: "2026-03-10", group: .legs, slot: 0, soil: 0, face: 0, monster: "m31"
        )
        progress.picked = [plain, sneaky]
        progress.soilChoices = ["2026-03-11": 2]
        XCTAssertEqual(try roundTrip(progress), progress)
        XCTAssertEqual(progress.sanitized(), progress)
    }

    func test壞掉的數字夾回來() {
        var progress = TowerProgress()
        progress.round = 1_000_000
        progress.zone = 99
        progress.floor = -4
        progress.stones = Int.max
        progress.bossCells = -3
        progress.charges = ["dead", "sword"]
        progress.bossHits = ["dead": 99, "sword": 1]
        progress.granted = ["2026-03-10": ["dead": Int.max], "壞日期": ["sword": 2]]
        let clean = progress.sanitized()
        XCTAssertEqual(clean.round, 20)
        XCTAssertEqual(clean.zone, 5)
        XCTAssertEqual(clean.floor, 0)
        XCTAssertGreaterThan(clean.stones, 0)
        XCTAssertEqual(clean.bossCells, 1)
        XCTAssertEqual(clean.charges, ["dead"])
        XCTAssertEqual(clean.bossHits, ["dead": 20])
        XCTAssertEqual(clean.granted["2026-03-10"], ["dead": 12])
        progress.bossCells = 500
        XCTAssertEqual(progress.sanitized().bossCells, 20)
        progress.charges = Array(repeating: "dead", count: 5000)
        XCTAssertEqual(progress.sanitized().chargeTotal, 999)
    }
}
