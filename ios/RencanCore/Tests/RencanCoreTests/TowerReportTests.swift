import XCTest

@testable import RencanCore

// 妖怪廚房畫面要的數字（TowerReport.swift）與帶招、戰力（Tower.swift），2026-12-20。
// 身高 174 的男性，體重 70 公斤。深蹲 100 公斤 5 下：估計 1RM 116.67，比值 1.667，圓滿（第 4 階）。
// 臥推 62.5 公斤 5 下：估計 1RM 72.9，比值 1.04，大成（第 3 階）。

private func weighing(on date: String) -> MeasurementEntry {
    MeasurementEntry(id: date, date: date, weightKg: 70, bodyFatPercent: 15)
}

private func lift(_ move: MoveKey, kg: Double, reps: Int, on date: String) -> LiftEntry {
    LiftEntry(id: date + move.rawValue, date: date, move: move, kg: kg, reps: reps, sets: 3)
}

private func digest(_ lifts: [LiftEntry], measured: Bool = true) throws -> Digest {
    try Digest(
        measurements: measured ? [weighing(on: "2026-03-01")] : [], lifts: lifts, heightCm: 174,
        sex: .male, today: "2026-03-11"
    )
}

private func twoMoves() -> [LiftEntry] {
    let squat = lift(.squat, kg: 100, reps: 5, on: "2026-03-09")
    let bench = lift(.bench, kg: 62.5, reps: 5, on: "2026-03-10")
    return [squat, bench]
}

private func atGate(zone: Int) -> TowerProgress {
    var progress = TowerProgress()
    progress.zone = zone
    progress.floor = TowerTables.floorsPerZone
    progress.defeatedBosses = zone
    return progress
}

final class TowerPowerTests: XCTestCase {
    func test戰力全部來自真的紀錄() throws {
        let summary = try digest(twoMoves())
        let power = TowerPower(digest: summary, loadout: TowerLoadout())
        let points = try XCTUnwrap(summary.realm).cultivation.total
        XCTAssertEqual(power.points, points)
        XCTAssertEqual(power.attack, points)
        XCTAssertEqual(power.trainDays, 2)
        XCTAssertEqual(power.sectRank, summary.sect.rankIndex)
        XCTAssertEqual(power.levelByGroup[.legs], 4)
        XCTAssertEqual(power.levelByGroup[.push], 3)
        XCTAssertEqual(power.levelByGroup[.pull], 0)
        XCTAssertEqual(power.levelByGroup[.home], 0)
    }

    func test一筆紀錄都沒有也打得動() throws {
        let power = TowerPower(digest: try digest([], measured: false), loadout: TowerLoadout())
        XCTAssertEqual(power.points, 0)
        XCTAssertEqual(power.attack, 10)
        XCTAssertEqual(power.counterMultiplier(against: .legs), 1)
    }

    func test沒選就自動帶這一排等級最高的() throws {
        let front = lift(.frontSquat, kg: 40, reps: 5, on: "2026-03-08")
        let cards = try digest(twoMoves() + [front]).moveCards
        XCTAssertEqual(TowerLoadout().card(for: .legs, in: cards)?.move.key, .squat)
        XCTAssertNil(TowerLoadout().card(for: .pull, in: cards))
    }

    func test選了就帶選的那一門別排的不算() throws {
        let front = lift(.frontSquat, kg: 40, reps: 5, on: "2026-03-08")
        let summary = try digest(twoMoves() + [front])
        let frontSquat = try XCTUnwrap(Tables.moves.first { $0.key == .frontSquat })
        var loadout = TowerLoadout()
        loadout.choose(frontSquat)
        XCTAssertEqual(loadout.card(for: .legs, in: summary.moveCards)?.move.key, .frontSquat)
        // 腿那一排選的功法不會跑到推那一排
        XCTAssertEqual(loadout.card(for: .push, in: summary.moveCards)?.move.key, .bench)
        let power = TowerPower(digest: summary, loadout: loadout)
        let frontLevel = summary.moveCards.first { $0.move.key == .frontSquat }?.level
        XCTAssertEqual(power.levelByGroup[.legs], frontLevel)
    }

    func test選的那門還沒練過就照自動的() throws {
        let cards = try digest(twoMoves()).moveCards
        var loadout = TowerLoadout()
        loadout.chosen[MoveGroup.legs.rawValue] = MoveKey.hipThrust.rawValue
        XCTAssertEqual(loadout.card(for: .legs, in: cards)?.move.key, .squat)
    }
}

final class TowerSceneTests: XCTestCase {
    private let weak = TowerPower(points: 10, sectRank: 0, trainDays: 0, levelByGroup: [:])

    func test剛開始眼前是第一區第一層的第一種小怪() {
        let scene = TowerReporter.scene(TowerProgress(), power: weak)
        XCTAssertEqual(scene.phase, .clearing)
        XCTAssertEqual(scene.zone.name, "柴房")
        XCTAssertEqual(scene.floorNumber, 1)
        XCTAssertEqual(scene.clearedFloors, 0)
        XCTAssertEqual(scene.targetCode, "m11")
        XCTAssertEqual(scene.weakness, .legs)
        XCTAssertEqual(scene.healthFraction, 1)
        XCTAssertEqual(scene.damagePerSecond, 10)
        XCTAssertEqual(scene.secondsLeft, 540, accuracy: 1e-6)
    }

    func test打到一半血條跟著少() {
        var progress = TowerProgress()
        progress.damage = 1350
        let scene = TowerReporter.scene(progress, power: weak)
        XCTAssertEqual(scene.healthFraction, 0.75, accuracy: 1e-9)
        XCTAssertEqual(scene.secondsLeft, 405, accuracy: 1e-6)
    }

    func test修為到了眼前換成關主() {
        let strong = TowerPower(points: 60, sectRank: 0, trainDays: 0, levelByGroup: [:])
        let scene = TowerReporter.scene(atGate(zone: 0), power: strong)
        XCTAssertEqual(scene.phase, .boss)
        XCTAssertEqual(scene.targetCode, "b1")
        XCTAssertEqual(scene.targetName, "破掃帚精")
        XCTAssertNil(scene.weakness)
        XCTAssertEqual(scene.floorNumber, 10)
        XCTAssertEqual(scene.clearedFloors, 10)
        // 歷練留下來的傷害不算在關主頭上
        var roaming = atGate(zone: 0)
        roaming.damage = 3000
        XCTAssertEqual(TowerReporter.scene(roaming, power: strong).healthFraction, 1)
    }

    func test配招式頁每種妖怪打得快不快看那一排的等級() {
        let levels: [MoveGroup: Int] = [.legs: 4, .push: 1, .pull: 0]
        let power = TowerPower(points: 100, sectRank: 0, trainDays: 0, levelByGroup: levels)
        let rows = TowerReporter.matchups(zone: 0, power: power)
        XCTAssertEqual(rows.map(\.monster.code), ["m11", "m12", "m13"])
        XCTAssertEqual(rows.map(\.pace), [.fast, .steady, .slow])
        XCTAssertEqual(TowerPace(level: 3), .smooth)
        XCTAssertEqual(TowerPace(level: 2), .steady)
        XCTAssertEqual(TowerPace(level: 5), .fast)
    }
}

final class TowerGateHintTests: XCTestCase {
    func test不是卡在關主前就沒有提示() throws {
        let summary = try digest(twoMoves())
        XCTAssertNil(TowerReporter.gateHint(TowerProgress(), digest: summary))
        // 第 1 區關主只要 60，修為早就過了：在打關主，不算卡住
        XCTAssertNil(TowerReporter.gateHint(atGate(zone: 0), digest: summary))
    }

    func test只記修煉沒量體重還差多少只能靠道行() throws {
        // 一個修煉日 10 點，第 1 區關主要 60：差 50，再練 5 天
        let squat = lift(.squat, kg: 100, reps: 5, on: "2026-03-09")
        let summary = try digest([squat], measured: false)
        let hint = try XCTUnwrap(TowerReporter.gateHint(atGate(zone: 0), digest: summary))
        XCTAssertEqual(hint.stageLabel, "築基中期")
        XCTAssertEqual(hint.pointsNeeded, 50)
        XCTAssertEqual(hint.trainDaysAlone, 5)
        XCTAssertNil(hint.moveStep)
        XCTAssertEqual(hint.trainDaysAfterStep, 5)
    }

    func test卡在關主前告訴你還差多少練哪一門最近() throws {
        let summary = try digest(twoMoves())
        let points = try XCTUnwrap(summary.realm).cultivation.total
        let zone = try XCTUnwrap(summary.realm).standing.stageRank
        let hint = try XCTUnwrap(TowerReporter.gateHint(atGate(zone: zone), digest: summary))
        let gate = TowerTables.gatePoints(zone: zone)
        XCTAssertEqual(hint.pointsNeeded, gate - points)
        XCTAssertEqual(hint.stageLabel, Formulas.realmOf(points: gate).label)
        XCTAssertEqual(hint.trainDaysAlone, (gate - points + 9) / 10)
        // 深蹲比值 1.667 在圓滿（1.5）到化境（2.0）走了三分之一；臥推 1.04 剛過大成。深蹲比較近
        let step = try XCTUnwrap(hint.moveStep)
        XCTAssertEqual(step.move.key, .squat)
        XCTAssertEqual(step.nextLevelName, "化境")
        XCTAssertEqual(step.points, 250)
        let squatCard = try XCTUnwrap(summary.moveCards.first { $0.move.key == .squat })
        XCTAssertEqual(step.kgNeeded, squatCard.kgToNextLevel)
        XCTAssertNil(step.countNeeded)
        let rest = max(0, gate - points - 250)
        XCTAssertEqual(hint.trainDaysAfterStep, (rest + 9) / 10)
    }
}

final class TowerShopTests: XCTestCase {
    func test靈石夠就換到扣掉價錢() {
        var progress = TowerProgress()
        progress.stones = 1000
        progress.totalKills = 77
        guard case .bought(let next) = TowerReporter.buy("d01", progress: progress) else {
            return XCTFail("應該換得到")
        }
        XCTAssertEqual(next.stones, 700)
        XCTAssertEqual(next.ownedDecor, ["d01"])
        XCTAssertEqual(next.totalKills, 77)
    }

    func test靈石不夠告訴你還差幾顆() {
        var progress = TowerProgress()
        progress.stones = 250
        XCTAssertEqual(TowerReporter.buy("d01", progress: progress), .notEnough(missing: 50))
    }

    func test換過的不會再扣一次() {
        var progress = TowerProgress()
        progress.stones = 5000
        progress.ownedDecor = ["d01"]
        XCTAssertEqual(TowerReporter.buy("d01", progress: progress), .alreadyOwned)
    }

    func test不認得的代號換不到() {
        var progress = TowerProgress()
        progress.stones = 99_999
        XCTAssertEqual(TowerReporter.buy("sword", progress: progress), .unknown)
    }
}

final class TowerFloorTimeTests: XCTestCase {
    private let beginner = TowerPower(points: 0, sectRank: 0, trainDays: 0, levelByGroup: [:])

    func test剛開始一層要四十五分鐘() {
        // 第 1 區一隻 5400 血，最少攻擊 10：一隻 540 秒，一層五隻 2700 秒
        let seconds = TowerReporter.floorSecondsLeft(TowerProgress(), power: beginner)
        XCTAssertEqual(seconds, 2700, accuracy: 0.001)
    }

    func test打到一半只算剩下的() {
        var progress = TowerProgress()
        progress.killsInFloor = 2
        progress.damage = 2700
        // 眼前這隻剩一半 270 秒，後面還有兩隻 1080 秒
        let seconds = TowerReporter.floorSecondsLeft(progress, power: beginner)
        XCTAssertEqual(seconds, 1350, accuracy: 0.001)
    }

    func test不在清層就是零() {
        XCTAssertEqual(TowerReporter.floorSecondsLeft(atGate(zone: 0), power: beginner), 0)
    }
}
