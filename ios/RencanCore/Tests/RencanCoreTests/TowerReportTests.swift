import XCTest

@testable import RencanCore

// 妖怪廚房畫面要的東西：升招式清單、打不過關主時還差多少、換擺設。全部是假資料。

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

final class TowerSkillTests: XCTestCase {
    private func skill(
        _ group: MoveGroup, _ progress: TowerProgress, _ digest: Digest
    ) throws -> TowerSkill {
        let skills = TowerReporter.skills(progress, digest: digest)
        return try XCTUnwrap(skills.first { $0.group == group })
    }

    func test四排照順序沒練過的寫還沒練() throws {
        let skills = TowerReporter.skills(TowerProgress(), digest: try digest(twoMoves()))
        XCTAssertEqual(skills.map(\.group), MoveGroup.allCases)
        XCTAssertEqual(skills.last?.upgrade, .untrained)
        XCTAssertEqual(skills.last?.level, 0)
        XCTAssertEqual(skills.first?.move?.key, .squat)
        XCTAssertEqual(skills.first?.level, 1)
    }

    func test自動帶等級最高的那一門() throws {
        let extra = lift(.frontSquat, kg: 20, reps: 5, on: "2026-03-10")
        let row = try skill(.legs, TowerProgress(), try digest(twoMoves() + [extra]))
        XCTAssertEqual(row.move?.key, .squat)
        XCTAssertEqual(row.stageName, "圓滿")
        XCTAssertEqual(row.levelCap, 40)
    }

    func test靈石不夠寫還差幾顆夠了就升() throws {
        let mine = try digest(twoMoves())
        var progress = TowerProgress()
        progress.stones = 30
        XCTAssertEqual(try skill(.legs, progress, mine).upgrade, .short(cost: 40, missing: 10))
        XCTAssertEqual(
            TowerReporter.upgrade(.legs, progress: progress, digest: mine), .refused
        )
        progress.stones = 50
        let result = TowerReporter.upgrade(.legs, progress: progress, digest: mine)
        guard case .upgraded(let next) = result else { return XCTFail("該升得上去") }
        XCTAssertEqual(next.stones, 10)
        XCTAssertEqual(next.boughtLevel(.legs), 2)
        XCTAssertEqual(next.boughtLevel(.push), 1)
    }

    func test升到頂要真的練到下一階() throws {
        let mine = try digest(twoMoves())
        var progress = TowerProgress()
        progress.stones = 9_999_999
        progress.skillLevels = ["腿": 40, "推": 99]
        XCTAssertEqual(try skill(.legs, progress, mine).upgrade, .needsStage(nextStage: "化境"))
        XCTAssertEqual(try skill(.push, progress, mine).level, 30)
        XCTAssertEqual(
            TowerReporter.upgrade(.legs, progress: progress, digest: mine), .refused
        )
    }

    func test沒練過的排升不了() throws {
        let mine = try digest(twoMoves())
        var progress = TowerProgress()
        progress.stones = 9999
        let result = TowerReporter.upgrade(.home, progress: progress, digest: mine)
        XCTAssertEqual(result, .refused)
    }
}

final class TowerBossHintTests: XCTestCase {
    func test差的戰力補上去就打得贏() throws {
        let mine = try digest(twoMoves())
        var progress = TowerProgress()
        progress.zone = 4
        let hint = TowerReporter.bossHint(progress, digest: mine)
        let force = TowerForce(power: TowerPower(digest: mine), progress: progress)
        let enough = TowerForce(attack: force.attack + hint.attackNeeded, levels: force.levels)
        XCTAssertTrue(enough.canBeatBoss(floorIndex: progress.floorIndex))
        let short = TowerForce(attack: enough.attack - 1, levels: force.levels)
        XCTAssertFalse(short.canBeatBoss(floorIndex: progress.floorIndex))
        XCTAssertFalse(hint.canUpgrade)
    }

    func test指出最接近升階的那一門() throws {
        var progress = TowerProgress()
        progress.zone = 4
        progress.stones = 100
        let hint = TowerReporter.bossHint(progress, digest: try digest(twoMoves()))
        let step = try XCTUnwrap(hint.moveStep)
        XCTAssertGreaterThan(step.points, 0)
        XCTAssertGreaterThan(try XCTUnwrap(step.kgNeeded), 0)
        XCTAssertTrue(hint.canUpgrade)
    }

    func test什麼都沒練過就沒有那一門() throws {
        let hint = TowerReporter.bossHint(TowerProgress(), digest: try digest([]))
        XCTAssertNil(hint.moveStep)
        XCTAssertGreaterThanOrEqual(hint.attackNeeded, 1)
    }
}

final class TowerShopTests: XCTestCase {
    func test靈石夠就換到扣掉價錢() {
        var progress = TowerProgress()
        progress.stones = 1300
        progress.totalKills = 77
        guard case .bought(let next) = TowerReporter.buy("d01", progress: progress) else {
            return XCTFail("應該換得到")
        }
        XCTAssertEqual(next.stones, 300)
        XCTAssertEqual(next.ownedDecor, ["d01"])
        XCTAssertEqual(next.totalKills, 77)
    }

    func test靈石不夠告訴你還差幾顆() {
        var progress = TowerProgress()
        progress.stones = 250
        XCTAssertEqual(TowerReporter.buy("d01", progress: progress), .notEnough(missing: 750))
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
