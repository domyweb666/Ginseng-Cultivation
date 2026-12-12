import XCTest

@testable import RencanCore

/// 第四排「居家」七門（2026-12-12 加）。門檻照 Strength Level 的徒手次數標準，
/// 怎麼來的寫在 .vibe/功法擴充草案.md 第二段。
/// 一組做幾下換成比值：徒手做 n 下的比值 = 1 + n ÷ 30（只做一下是 1.0），跟雙槓撐體同一招；
/// 棒式不換算，直接拿秒數比門檻。下面的體重都是 70 公斤，徒手（額外負重 0）。
final class HomeMoveTests: XCTestCase {
    private let bodyweight = [HomeMoveTests.weighing70()]

    private func move(_ key: MoveKey) throws -> Move {
        try XCTUnwrap(Tables.moves.first { $0.key == key })
    }

    /// 徒手做 reps 下（棒式是撐 reps 秒）是哪一階。
    private func levelName(_ key: MoveKey, reps: Int, sex: Sex = .male) throws -> String {
        let entry = lift(key, reps: reps)
        let calc = try XCTUnwrap(Formulas.liftCalc(entry, measurements: bodyweight))
        return Tables.levelNames[Formulas.moveLevel(move: calc.move, ratio: calc.ratio, sex: sex)]
    }

    // MARK: 排法

    func test居家是第四排七門排在腿推拉之後() throws {
        XCTAssertEqual(MoveGroup.allCases, [.legs, .push, .pull, .home])
        let home = Tables.moves.filter { $0.group == .home }.map(\.key)
        XCTAssertEqual(
            home, [.pushUp, .sitUp, .airSquat, .lunge, .gluteBridge, .superman, .plank]
        )
        XCTAssertEqual(Array(Tables.moves.suffix(home.count)).map(\.key), home)
        XCTAssertEqual(Tables.moves.count, 19)
        XCTAssertEqual(Tables.gymMoves.count, 12)
    }

    func test居家功法名不跟其他功法重複() {
        let names = Tables.moves.map(\.artName)
        XCTAssertEqual(Set(names).count, names.count)
    }

    func test居家六門看次數棒式看秒數() throws {
        for key in [MoveKey.pushUp, .sitUp, .airSquat, .lunge, .gluteBridge, .superman] {
            XCTAssertEqual(try move(key).unit, .reps)
        }
        XCTAssertEqual(try move(.plank).unit, .seconds)
        XCTAssertEqual(try move(.squat).unit, .load)
    }

    // MARK: 男性：一門至少一條，邊界剛好做到門檻那幾下就算過

    func test伏虎式伏地挺身40下是大成39下還是小成() throws {
        // 大成門檻 1 + 40 ÷ 30 = 2.333…
        XCTAssertEqual(try levelName(.pushUp, reps: 40), "大成")
        XCTAssertEqual(try levelName(.pushUp, reps: 39), "小成")
    }

    func test鯉躍式仰臥起坐25下是小成() throws {
        XCTAssertEqual(try levelName(.sitUp, reps: 25), "小成")
        XCTAssertEqual(try levelName(.sitUp, reps: 4), "未入門")
    }

    func test蹲山樁徒手深蹲75下是圓滿() throws {
        XCTAssertEqual(try levelName(.airSquat, reps: 75), "圓滿")
        XCTAssertEqual(try levelName(.airSquat, reps: 90), "化境")
    }

    func test弓步樁弓箭步做一下就是入門() throws {
        // 只做一下比值剛好 1.0，門檻也是 1.0（e1rm 做一下就是重量本身）
        XCTAssertEqual(try levelName(.lunge, reps: 1), "入門")
        XCTAssertEqual(try levelName(.lunge, reps: 35), "大成")
    }

    func test拱月橋臀橋70下是化境() throws {
        XCTAssertEqual(try levelName(.gluteBridge, reps: 70), "化境")
        XCTAssertEqual(try levelName(.gluteBridge, reps: 54), "大成")
    }

    func test鵬展翅超人式7下是入門8下是小成() throws {
        XCTAssertEqual(try levelName(.superman, reps: 7), "入門")
        XCTAssertEqual(try levelName(.superman, reps: 8), "小成")
    }

    func test鐵板橋棒式直接比秒數() throws {
        // 男性門檻 10、40、75、95、120 秒
        XCTAssertEqual(try levelName(.plank, reps: 9), "未入門")
        XCTAssertEqual(try levelName(.plank, reps: 60), "小成")
        XCTAssertEqual(try levelName(.plank, reps: 120), "化境")
        let found = Formulas.liftCalc(lift(.plank, reps: 60), measurements: bodyweight)
        let calc = try XCTUnwrap(found)
        XCTAssertEqual(calc.ratio, 60)
    }

    func test男性門檻是次數照1加次數除30換的() throws {
        XCTAssertEqual(try move(.pushUp).thresholds, [5, 20, 40, 50, 60].map(ratio))
        XCTAssertEqual(try move(.sitUp).thresholds, [5, 25, 55, 70, 90].map(ratio))
        XCTAssertEqual(try move(.airSquat).thresholds, [2, 25, 55, 75, 90].map(ratio))
        XCTAssertEqual(try move(.lunge).thresholds, [1, 15, 35, 50, 65].map(ratio))
        XCTAssertEqual(try move(.gluteBridge).thresholds, [1, 15, 40, 55, 70].map(ratio))
        XCTAssertEqual(try move(.superman).thresholds, [1, 8, 25, 35, 45].map(ratio))
        XCTAssertEqual(try move(.plank).thresholds, [10, 40, 75, 95, 120])
    }

    // MARK: 女性：照 Strength Level 女性的次數另訂，不照男性乘係數

    func test女性門檻照女性的次數另訂() throws {
        XCTAssertEqual(try move(.pushUp).femaleThresholds, [1, 7, 20, 25, 30].map(ratio))
        XCTAssertEqual(try move(.sitUp).femaleThresholds, [1, 15, 40, 60, 75].map(ratio))
        XCTAssertEqual(try move(.airSquat).femaleThresholds, [1, 10, 40, 55, 70].map(ratio))
        XCTAssertEqual(try move(.lunge).femaleThresholds, [1, 9, 25, 40, 50].map(ratio))
        XCTAssertEqual(try move(.gluteBridge).femaleThresholds, [1, 10, 30, 45, 60].map(ratio))
        XCTAssertEqual(try move(.superman).femaleThresholds, [1, 10, 25, 30, 40].map(ratio))
        XCTAssertEqual(try move(.plank).femaleThresholds, [15, 35, 60, 80, 95])
    }

    func test女性伏地挺身20下是大成男性只算小成() throws {
        XCTAssertEqual(try levelName(.pushUp, reps: 20, sex: .female), "大成")
        XCTAssertEqual(try levelName(.pushUp, reps: 20, sex: .male), "小成")
    }

    func test女性棒式60秒是大成() throws {
        XCTAssertEqual(try levelName(.plank, reps: 60, sex: .female), "大成")
    }

    // MARK: 記一筆預覽：居家講還差幾下、幾秒，不講公斤

    func test伏地挺身39下的預覽是再做1下升大成() throws {
        let preview = try XCTUnwrap(
            Digest.preview(move: move(.pushUp), kg: 0, reps: 39, bodyweightKg: 70, sex: .male)
        )
        XCTAssertEqual(preview.level, 2)
        XCTAssertEqual(preview.countToNextLevel, 1)
        XCTAssertNil(preview.kgToNextLevel)
    }

    func test棒式60秒的預覽是再撐15秒升大成() throws {
        let preview = try XCTUnwrap(
            Digest.preview(move: move(.plank), kg: 0, reps: 60, bodyweightKg: 70, sex: .male)
        )
        XCTAssertEqual(preview.level, 2)
        XCTAssertEqual(preview.countToNextLevel, 15)
    }

    func test化境之後沒有下一階() throws {
        let preview = try XCTUnwrap(
            Digest.preview(move: move(.plank), kg: 0, reps: 200, bodyweightKg: 70, sex: .male)
        )
        XCTAssertEqual(preview.level, 5)
        XCTAssertNil(preview.countToNextLevel)
    }

    func test槓鈴功法的預覽照舊講公斤不講次數() throws {
        let preview = try XCTUnwrap(
            Digest.preview(move: move(.squat), kg: 60, reps: 5, bodyweightKg: 70, sex: .male)
        )
        XCTAssertNotNil(preview.kgToNextLevel)
        XCTAssertNil(preview.countToNextLevel)
    }

    // MARK: 範圍：居家一組最多 200 下、棒式最多 600 秒，槓鈴照舊 50 下

    func test居家次數可以超過50下槓鈴不行() {
        XCTAssertNoThrow(try Validation.check(lift(.pushUp, reps: 80)))
        XCTAssertThrowsError(try Validation.check(lift(.squat, reps: 80))) { error in
            XCTAssertEqual(error as? RencanError, .repsOutOfRange)
        }
    }

    func test棒式600秒可以601秒不行() {
        XCTAssertNoThrow(try Validation.check(lift(.plank, reps: 600)))
        XCTAssertThrowsError(try Validation.check(lift(.plank, reps: 601))) { error in
            XCTAssertEqual(error as? RencanError, .repsOutOfRange)
        }
    }

    // MARK: 功法卡

    func test居家功法卡的走勢畫次數不畫1RM() throws {
        let first = lift(.pushUp, reps: 20, on: "2026-03-01")
        let second = lift(.pushUp, reps: 25, on: "2026-03-08")
        let lifts = [first, second]
        let result = try Digest(
            measurements: bodyweight, lifts: lifts, heightCm: 175, sex: .male, today: "2026-03-09"
        )
        let card = try XCTUnwrap(result.moveCards.first { $0.move.key == .pushUp })
        XCTAssertEqual(card.history, [20, 25])
        XCTAssertEqual(card.levelName, "小成")
        XCTAssertEqual(card.countToNextLevel, 15)
        XCTAssertNil(card.kgToNextLevel)
    }

    /// 一筆體重 70 公斤的量測，日期早於所有測試用的修煉。
    private static func weighing70() -> MeasurementEntry {
        MeasurementEntry(id: "w", date: "2026-01-01", weightKg: 70, bodyFatPercent: 15)
    }

    /// 徒手的一筆。
    private func lift(_ key: MoveKey, reps: Int, on date: String = "2026-03-09") -> LiftEntry {
        LiftEntry(id: date + key.rawValue, date: date, move: key, kg: 0, reps: reps, sets: 1)
    }

    /// 門檻的換算：徒手做 n 下的比值（跟 Tables.homeRatios 同一個算式）。
    private func ratio(_ reps: Int) -> Double {
        Formulas.e1rm(loadKg: 1, reps: reps)
    }
}
