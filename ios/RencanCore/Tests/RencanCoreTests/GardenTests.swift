import XCTest

@testable import RencanCore

// 練完種下、隔天收成（2026-12-23）。全部是假資料。
// 寫死的「哪一隻」是用 .vibe/tools/garden_sim.py 的 preview() 算的，兩邊的骰子要一模一樣。

private let today = "2026-03-11"
private let yesterday = "2026-03-10"
private let morning = 7

private func lift(
    _ move: MoveKey, sets: Int = 3, on date: String = yesterday, at time: Int = 0
) -> LiftEntry {
    LiftEntry(
        id: date + move.rawValue + String(time), date: date, move: move, kg: 60, reps: 5,
        sets: sets, createdAtMs: time
    )
}

private func beds(
    _ progress: TowerProgress, _ lifts: [LiftEntry], on day: String = today, hour: Int = morning
) -> [GardenBed] {
    GardenEngine.beds(progress, lifts: lifts, measurements: [], today: day, hour: hour)
}

private func sprout(
    _ group: MoveGroup, _ slot: Int, soil: Int = 0, on day: String = "2026-01-01"
) -> GardenSprout {
    GardenSprout(day: day, group: group, slot: slot, soil: soil, face: 0)
}

private func reached(zone: Int, floor: Int = 0) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.floor = floor
    return progress
}

/// 從 2000-01-01 起一堆不同的日期，每個月只取前 28 天。
private func manyDays(_ count: Int) -> [String] {
    (0..<count).map { index in
        let parts = [2000 + index / 336, index / 28 % 12 + 1, index % 28 + 1]
        return parts.map { $0 < 10 ? "0" + String($0) : String($0) }.joined(separator: "-")
    }
}

private func ripeBed(_ day: String, _ group: MoveGroup = .legs, soil: Int = 0) -> GardenBed {
    GardenBed(day: day, group: group, soil: soil, isRipe: true)
}

final class GardenBedTests: XCTestCase {
    func test早上四點不行五點可以() {
        let lifts = [lift(.squat)]
        XCTAssertEqual(beds(TowerProgress(), lifts, hour: 4).map(\.isRipe), [false])
        XCTAssertEqual(beds(TowerProgress(), lifts, hour: 5).map(\.isRipe), [true])
        // 前天的半夜也能拔，今天的到晚上也不行
        let others = [lift(.squat, on: "2026-03-09"), lift(.squat, on: today)]
        XCTAssertEqual(beds(TowerProgress(), others, hour: 0).map(\.isRipe), [true, false])
        XCTAssertEqual(beds(TowerProgress(), others, hour: 23).map(\.isRipe), [true, false])
    }

    func test最近七天舊的在前更早未來壞日期不列() {
        let days = ["2026-03-04", "2026-03-05", today, yesterday, "2026-03-12", "昨天", "2026-02-30"]
        let found = beds(TowerProgress(), days.map { lift(.squat, on: $0) })
        XCTAssertEqual(found.map(\.day), ["2026-03-05", yesterday, today])
        XCTAssertEqual(beds(TowerProgress(), [lift(.squat)], on: "2026-99-99"), [])
        XCTAssertEqual(beds(TowerProgress(), []), [])
    }

    func test哪一排照組數一樣多取前面的() {
        let more = [lift(.squat, sets: 3), lift(.bench, sets: 2), lift(.dip, sets: 2)]
        XCTAssertEqual(beds(TowerProgress(), more).map(\.group), [.push])
        let tied = [lift(.plank, sets: 4), lift(.dead, sets: 4), lift(.ohp, sets: 4)]
        XCTAssertEqual(beds(TowerProgress(), tied).map(\.group), [.push])
        // 離譜的組數不會加到爆掉，零組也算練了
        let odd = [lift(.dead, sets: Int.max, at: 1), lift(.dead, sets: Int.max, at: 2)]
        XCTAssertEqual(beds(TowerProgress(), odd).map(\.group), [.pull])
        XCTAssertEqual(beds(TowerProgress(), [lift(.plank, sets: 0)]).map(\.group), [.home])
    }

    func test改組數刪掉重記多筆匯入都不會重複長() {
        var progress = TowerProgress()
        let several = [lift(.squat, at: 1), lift(.squat, at: 2), lift(.bench, sets: 1)]
        let first = beds(progress, several)
        XCTAssertEqual(first.count, 1)
        XCTAssertNotNil(GardenEngine.pick(&progress, bed: first[0]))
        let after = progress
        XCTAssertEqual(beds(progress, [lift(.squat, sets: 9)]), [])
        XCTAssertEqual(beds(progress, []), [])
        XCTAssertEqual(beds(progress, [lift(.bench, sets: 5, at: 99)]), [])
        // 匯入：拔過的那天多一筆不長，更早的不長，七天內沒拔過的才長
        let old = [lift(.dead, on: "2025-06-01"), lift(.dead, on: "2026-03-08")]
        let imported = [lift(.dead, sets: 9)] + old
        XCTAssertEqual(beds(progress, imported).map(\.day), ["2026-03-08"])
        XCTAssertNil(GardenEngine.pick(&progress, bed: ripeBed(yesterday, .pull)))
        XCTAssertEqual(progress, after)
    }

    func test換日線倒退再回來不會重複長() {
        var progress = TowerProgress()
        let lifts = [lift(.squat)]
        XCTAssertNotNil(GardenEngine.pick(&progress, bed: beds(progress, lifts)[0]))
        // 今天倒退成練的那一天，再倒退一天，再回來
        for day in [yesterday, "2026-03-09", today, "2026-03-12"] {
            XCTAssertEqual(beds(progress, lifts, on: day), [], day)
        }
    }

    func test還不能拔的拔不起來() {
        var progress = TowerProgress()
        let bed = beds(progress, [lift(.squat, on: today)])[0]
        XCTAssertNil(GardenEngine.pick(&progress, bed: bed))
        XCTAssertEqual(progress, TowerProgress())
    }
}

final class GardenSoilTests: XCTestCase {
    func test七種土照關主的順序() {
        XCTAssertEqual(GardenTables.soils.map(\.index), Array(0..<7))
        XCTAssertEqual(GardenTables.soils.map(\.prefix), ["", "帚", "水", "刀", "鐵", "蒸", "醬"])
        XCTAssertNil(GardenTables.soils[0].bossName)
        XCTAssertEqual(
            GardenTables.soils.compactMap(\.bossName), TowerTables.zones.map(\.bossName)
        )
    }

    func test有幾種土照進度算() {
        XCTAssertEqual(GardenEngine.soilCount(TowerProgress()), 1)
        XCTAssertEqual(GardenEngine.soilCount(reached(zone: 0, floor: 1)), 2)
        XCTAssertEqual(GardenEngine.soilCount(reached(zone: 1)), 2)
        XCTAssertEqual(GardenEngine.soilCount(reached(zone: 5, floor: 1)), 7)
        XCTAssertEqual(GardenEngine.soilCount(reached(zone: 99, floor: 99)), 7)
        var second = TowerProgress()
        second.round = 1
        XCTAssertEqual(GardenEngine.soilCount(second), 7)
    }

    func test這排收齊自動換土() {
        var progress = reached(zone: 1, floor: 1)
        let lifts = [lift(.squat)]
        XCTAssertEqual(beds(progress, lifts).map(\.soil), [2])
        progress.picked = (0..<3).map { sprout(.legs, $0, soil: 2) }
        XCTAssertEqual(beds(progress, lifts).map(\.soil), [1])
        // 別排沒收齊，還是睡最新的
        XCTAssertEqual(beds(progress, [lift(.bench)]).map(\.soil), [2])
        for soil in 0..<2 {
            progress.picked += (0..<3).map { sprout(.legs, $0, soil: soil) }
        }
        XCTAssertEqual(beds(progress, lifts).map(\.soil), [2])
    }

    func test沒拿到的土不收() {
        var progress = reached(zone: 0, floor: 1)
        for soil in [2, 6, 7, -1] {
            GardenEngine.chooseSoil(&progress, day: yesterday, soil: soil)
        }
        GardenEngine.chooseSoil(&progress, day: "昨天", soil: 0)
        XCTAssertEqual(progress.soilChoices, [:])
        GardenEngine.chooseSoil(&progress, day: yesterday, soil: 0)
        XCTAssertEqual(progress.soilChoices, [yesterday: 0])
        XCTAssertEqual(beds(progress, [lift(.squat)]).map(\.soil), [0])
        // 只管選的那一天
        XCTAssertEqual(beds(progress, [lift(.squat, on: today)]).map(\.soil), [1])
    }

    func test選項新的在前寫收到幾種() {
        var progress = reached(zone: 1)
        progress.picked = [sprout(.legs, 0), sprout(.legs, 0), sprout(.legs, 2), sprout(.push, 1)]
        let options = GardenEngine.soilOptions(progress, group: .legs)
        XCTAssertEqual(options.map(\.soil.index), [1, 0])
        XCTAssertEqual(options.map(\.found), [0, 2])
    }

    func test拔完選過的土就清掉() {
        var progress = reached(zone: 0, floor: 1)
        progress.soilChoices = ["2026-02-01": 1, yesterday: 0, today: 0]
        let harvest = GardenEngine.pick(&progress, bed: beds(progress, [lift(.squat)])[0])
        XCTAssertEqual(harvest?.sprout.soil, 0)
        XCTAssertEqual(progress.soilChoices, [today: 0])
    }
}

final class GardenPickTests: XCTestCase {
    func test骰子跟模擬那一份一模一樣() {
        var dice = GardenDice(seed: yesterday)
        XCTAssertEqual((0..<5).map { _ in dice.roll(100) }, [24, 42, 79, 89, 14])
        var other = GardenDice(seed: "2026-03-07")
        XCTAssertEqual((0..<5).map { _ in other.roll(100) }, [40, 35, 36, 80, 35])
    }

    func test寫死的那幾天長哪一隻() {
        var progress = TowerProgress()
        let first = GardenEngine.preview(progress, bed: ripeBed(yesterday))
        XCTAssertEqual([first.slot, first.face], [1, 2])
        XCTAssertFalse(first.isGold)
        XCTAssertNil(first.monster)
        XCTAssertTrue(GardenEngine.preview(progress, bed: ripeBed("2026-01-25")).isGold)
        // 第 4 隻是小怪，第 5 隻就不一定
        progress.picked = (0..<3).map { sprout(.home, $0) }
        XCTAssertEqual(GardenEngine.preview(progress, bed: ripeBed(yesterday)).monster, "m12")
        progress.picked.append(sprout(.home, 0))
        XCTAssertNil(GardenEngine.preview(progress, bed: ripeBed(yesterday)).monster)
    }

    func test第四隻是金的就不是小怪() {
        var progress = TowerProgress()
        progress.picked = (0..<3).map { sprout(.home, $0) }
        let golden = GardenEngine.preview(progress, bed: ripeBed("2026-01-25"))
        XCTAssertTrue(golden.isGold)
        XCTAssertNil(golden.monster)
    }

    func test看到的跟拔到的是同一隻同樣輸入同樣結果() {
        var progress = reached(zone: 2, floor: 3)
        var again = progress
        for day in manyDays(200) {
            let bed = ripeBed(day, day.hasSuffix("1") ? .push : .legs, soil: 3)
            let seen = GardenEngine.preview(progress, bed: bed)
            let harvest = GardenEngine.pick(&progress, bed: bed)
            XCTAssertEqual(harvest?.sprout, seen, day)
            XCTAssertEqual(GardenEngine.pick(&again, bed: bed), harvest, day)
        }
        XCTAssertEqual(progress.picked.count, 200)
        XCTAssertEqual(progress, again)
    }

    func test第一次拔到才是新的小怪不算() {
        var progress = TowerProgress()
        for day in manyDays(60) {
            let before = GardenEngine.kindsFound(progress)
            guard let harvest = GardenEngine.pick(&progress, bed: ripeBed(day)) else {
                return XCTFail(day)
            }
            let grown = GardenEngine.kindsFound(progress) - before
            XCTAssertEqual(grown, harvest.isNew ? 1 : 0, day)
            if harvest.sprout.monster != nil { XCTAssertFalse(harvest.isNew) }
        }
        XCTAssertTrue(progress.picked.contains { $0.monster != nil })
        XCTAssertEqual(GardenEngine.kindsFound(progress), 3)
    }

    func test長期機率大致對() {
        var progress = reached(zone: 1)
        progress.picked = [0, 1, 0, 1, 0].map { sprout(.legs, $0) }
        let all = manyDays(4000).map { GardenEngine.preview(progress, bed: ripeBed($0)) }
        let golds = all.filter(\.isGold).count
        XCTAssertEqual(Double(golds) / 4000, 0.06, accuracy: 0.015)
        let monsters = all.compactMap(\.monster)
        XCTAssertEqual(Double(monsters.count) / 4000, 0.094, accuracy: 0.02)
        // 只有走到過的兩區
        XCTAssertEqual(Set(monsters), ["m11", "m12", "m13", "m21", "m22", "m23"])
        // 缺的那一種：八成，加上剩下兩成裡的三分之一
        let missing = all.filter { $0.slot == 2 }.count
        XCTAssertEqual(Double(missing) / 4000, 0.867, accuracy: 0.025)
        XCTAssertEqual(Set(all.map(\.face)), [0, 1, 2, 3])
    }
}

final class GardenDexTests: XCTestCase {
    func test十二種身形代號跟圖檔一樣() {
        let codes = GardenTables.kinds.map(\.code)
        XCTAssertEqual(codes.count, 12)
        XCTAssertEqual(Array(codes.prefix(4)), ["legs0", "legs1", "legs2", "push0"])
        XCTAssertEqual(Array(codes.suffix(4)), ["pull2", "home0", "home1", "home2"])
        XCTAssertEqual(Set(GardenTables.kinds.map(\.name)).count, 12)
    }

    func test名字() {
        XCTAssertEqual(GardenEngine.name(of: sprout(.legs, 0)), "大腿蔘")
        XCTAssertEqual(GardenEngine.name(of: sprout(.legs, 0, soil: 4)), "鐵大腿蔘")
        let golden = GardenSprout(
            day: today, group: .legs, slot: 0, soil: 4, face: 0, isGold: true
        )
        XCTAssertEqual(GardenEngine.name(of: golden), "金大腿蔘")
        let sneaky = GardenSprout(
            day: today, group: .legs, slot: 0, soil: 4, face: 0, monster: "m41"
        )
        XCTAssertEqual(GardenEngine.name(of: sneaky), "噴火的辣椒妖")
    }

    func test圖鑑只數這塊土的() {
        var progress = TowerProgress()
        progress.picked = [sprout(.legs, 1), sprout(.legs, 1), sprout(.home, 2, soil: 1)]
        progress.picked.append(
            GardenSprout(day: today, group: .legs, slot: 0, soil: 0, face: 0, monster: "m11")
        )
        let rows = GardenEngine.dex(progress, soil: 0)
        XCTAssertEqual(rows.map(\.kind), GardenTables.kinds)
        XCTAssertEqual(rows.map(\.count), [0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual(GardenEngine.kindsFound(progress), 2)
    }

    func test壞掉的存檔不會查表出界() {
        var progress = reached(zone: -3, floor: 99)
        let wild = GardenSprout(
            day: yesterday, group: .legs, slot: 99, soil: -7, face: Int.max, monster: "m99"
        )
        progress.picked = [wild, sprout(.push, -1, soil: Int.max)]
        progress.soilChoices = [today: 999, "昨天": 0]
        let clean = progress.sanitized()
        XCTAssertEqual(clean.picked.map(\.slot), [2, 0])
        XCTAssertEqual(clean.picked.map(\.soil), [0, 6])
        XCTAssertEqual(clean.picked.map(\.face), [3, 0])
        XCTAssertNil(clean.picked[0].monster)
        XCTAssertEqual(clean.soilChoices, [:])
        XCTAssertEqual(clean, clean.sanitized())
        // 夾回來而不是丟掉，那一天才不會再長一次
        XCTAssertEqual(beds(progress, [lift(.squat)]), [])
        XCTAssertEqual(GardenEngine.name(of: wild), "馬步蔘")
        XCTAssertEqual(GardenEngine.dex(progress, soil: 99).count, 12)
        XCTAssertEqual(GardenEngine.kindsFound(progress), 2)
        let odd = GardenEngine.preview(progress, bed: ripeBed(today, soil: -5))
        XCTAssertEqual(odd.soil, 0)
        XCTAssertNotNil(GardenEngine.pick(&progress, bed: ripeBed(today, soil: 99)))
    }
}
