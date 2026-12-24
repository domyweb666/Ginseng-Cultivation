import XCTest

@testable import RencanCore

// Siri 回的那一句話（組塊 H，PRD S17、S18）。每一種情況一條，整句比對。
// 記修煉：身高 174 的男性，體重 70 公斤、體脂 18%、去脂 61.6，體魄 695（跟 JudgementTests 同一筆）。
// 問境界：體重 70.4、體脂 14.2% 的體魄是 514，築基後期（跟 DigestTests 同一筆）。
// 修為怎麼算出來的看 CultivationTests 檔頭。

private let heightCm: Double = 174

private func weighing(
    _ kg: Double, bodyFat: Double, on date: String, leanMassKg: Double? = nil
) -> MeasurementEntry {
    MeasurementEntry(
        id: date, date: date, weightKg: kg, bodyFatPercent: bodyFat, leanMassKg: leanMassKg
    )
}

private func lift(
    _ move: MoveKey, kg: Double, reps: Int = 5, sets: Int = 1, on date: String = "2026-01-20"
) -> LiftEntry {
    LiftEntry(id: date + move.rawValue, date: date, move: move, kg: kg, reps: reps, sets: sets)
}

/// 一月份連續幾天，每天深蹲 60 公斤 5 下（體重 70 時是小成）。
private func squatDays(_ count: Int) -> [LiftEntry] {
    (1...count).map { day in
        lift(.squat, kg: 60, on: day < 10 ? "2026-01-0\(day)" : "2026-01-\(day)")
    }
}

/// 從 2022-01-01 起連續 count 天的日期字串：拿來堆道行。體魄最多 6214，光靠量測到不了飛升。
private func dailyDates(_ count: Int) -> [String] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
    let start = DateComponents(calendar: calendar, year: 2022, month: 1, day: 1).date ?? Date()
    return (0..<count).map { offset in
        let date = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0
        )
    }
}

private struct OtherError: Error {}

/// 記修煉（片 H1）。判定用 Judgement 真的算一次，跟 app 存檔時走同一條路。
final class SiriLogReplyTests: XCTestCase {
    private let body = [weighing(70, bodyFat: 18, on: "2025-12-01", leanMassKg: 61.6)]

    private func reply(
        _ new: LiftEntry, before: [LiftEntry], measurements: [MeasurementEntry]
    ) throws -> String {
        let judgement = try Judgement.liftOutcome(
            new: new, before: before, measurements: measurements, heightCm: heightCm, sex: .male
        )
        let move = try XCTUnwrap(Tables.moves.first { $0.key == new.move })
        return SiriReply.logged(judgement, move: move, kg: new.kg, reps: new.reps, sets: new.sets)
    }

    func test修煉加1回記了什麼估計1RM與這一組的等級() throws {
        let text = try reply(lift(.squat, kg: 60), before: squatDays(3), measurements: body)
        XCTAssertEqual(text, "記下了坐馬樁 60 公斤 5 下，修煉 +1。大概最重能舉 70 公斤，這一組算小成。")
    }

    func test講了3組回覆裡帶組數沒講就不提() throws {
        let three = lift(.squat, kg: 60, sets: 3)
        let text = try reply(three, before: squatDays(3), measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 60 公斤 5 下 3 組，修煉 +1。大概最重能舉 70 公斤，這一組算小成。"
        )
    }

    func test功法突破回升到哪一階() throws {
        let text = try reply(lift(.squat, kg: 80), before: squatDays(3), measurements: body)
        XCTAssertEqual(text, "記下了坐馬樁 80 公斤 5 下，功法突破。大概最重能舉 93 公斤，升到大成。")
    }

    func test功法精進而且重量有小數照樣唸出來() throws {
        let text = try reply(lift(.squat, kg: 62.5), before: squatDays(3), measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 62.5 公斤 5 下，功法精進。大概最重能舉 73 公斤，這一組算小成。"
        )
    }

    func test這門功法第一次記回開練了() throws {
        let text = try reply(lift(.bench, kg: 40), before: squatDays(3), measurements: body)
        XCTAssertEqual(
            text, "記下了推山掌 40 公斤 5 下，這門功法開練了。大概最重能舉 47 公斤，這一組算入門。"
        )
    }

    func test宗門晉升回新的身分() throws {
        let text = try reply(lift(.squat, kg: 60), before: squatDays(7), measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 60 公斤 5 下，宗門身分升到外門弟子。大概最重能舉 70 公斤，這一組算小成。"
        )
    }

    func test宗門晉升同時突破也講升到哪一階() throws {
        let text = try reply(lift(.squat, kg: 80), before: squatDays(7), measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 80 公斤 5 下，宗門身分升到外門弟子。大概最重能舉 93 公斤，升到大成。"
        )
    }

    func test沒量過體重只回修煉加1與一句提醒() throws {
        let text = try reply(lift(.squat, kg: 60), before: squatDays(3), measurements: [])
        XCTAssertEqual(text, "記下了坐馬樁 60 公斤 5 下，修煉 +1。量過體重才算得出等級。")
    }

    func test第一筆修煉回引氣入體() throws {
        // 55 公斤是入門：修為 695 + 50 + 10 = 755，還在築基後期
        let text = try reply(lift(.squat, kg: 55), before: [], measurements: body)
        XCTAssertEqual(text, "記下了坐馬樁 55 公斤 5 下，引氣入體。大概最重能舉 64 公斤，這一組算入門。")
    }

    func test境界突破回突破到哪一期() throws {
        // 60 公斤是小成：修為 695 + 150 + 10 = 855，從築基後期到金丹初期
        let text = try reply(lift(.squat, kg: 60), before: [], measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 60 公斤 5 下，境界突破到金丹初期。大概最重能舉 70 公斤，這一組算小成。"
        )
    }

    func test同一個大境界裡的突破也講突破到哪一期() throws {
        // 沒量過：5 天修為 50，第 6 天 60 到築基中期
        let text = try reply(lift(.squat, kg: 60), before: squatDays(5), measurements: [])
        XCTAssertEqual(text, "記下了坐馬樁 60 公斤 5 下，境界突破到築基中期。量過體重才算得出等級。")
    }

    func test沒量過體重的第一筆回引氣入體與一句提醒() throws {
        let text = try reply(lift(.squat, kg: 60), before: [], measurements: [])
        XCTAssertEqual(text, "記下了坐馬樁 60 公斤 5 下，引氣入體。量過體重才算得出等級。")
    }

    func test隔21天回出關() throws {
        let back = lift(.squat, kg: 60, on: "2026-01-24")
        let text = try reply(back, before: squatDays(3), measurements: body)
        XCTAssertEqual(text, "記下了坐馬樁 60 公斤 5 下，出關。大概最重能舉 70 公斤，這一組算小成。")
    }

    func test出關同時功法突破只講突破() throws {
        let back = lift(.squat, kg: 80, on: "2026-01-24")
        let text = try reply(back, before: squatDays(3), measurements: body)
        XCTAssertEqual(text, "記下了坐馬樁 80 公斤 5 下，功法突破。大概最重能舉 93 公斤，升到大成。")
    }

    func test沒量過體重破紀錄回功法精進與一句提醒() throws {
        let text = try reply(lift(.squat, kg: 62.5), before: squatDays(3), measurements: [])
        XCTAssertEqual(text, "記下了坐馬樁 62.5 公斤 5 下，功法精進。量過體重才算得出等級。")
    }

    func test引體向上徒手寫自重回幾倍體重() throws {
        let pull = lift(.pull, kg: 0, reps: 8)
        let text = try reply(pull, before: squatDays(3), measurements: body)
        XCTAssertEqual(
            text, "記下了攀雲梯不加重 8 下，這門功法開練了。等於 1.27 倍體重的拉力，這一組算小成。"
        )
    }

    func test引體向上加重寫自重加幾公斤() throws {
        let pull = lift(.pull, kg: 5, reps: 8)
        let text = try reply(pull, before: squatDays(3), measurements: body)
        let tail = "等於 1.36 倍體重的拉力，這一組算大成。"
        XCTAssertEqual(text, "記下了攀雲梯多加 5 公斤 8 下，這門功法開練了。" + tail)
    }

    func test還沒到入門門檻回這一組算未入門() throws {
        let text = try reply(lift(.squat, kg: 40), before: squatDays(3), measurements: body)
        XCTAssertEqual(
            text, "記下了坐馬樁 40 公斤 5 下，修煉 +1。大概最重能舉 47 公斤，這一組算未入門。"
        )
    }

    func test次數超出範圍回沒記下與原因不說已記下() {
        let text = SiriReply.logFailure(RencanError.repsOutOfRange)
        XCTAssertEqual(text, "這筆沒記下：次數超出範圍。")
        XCTAssertFalse(text.contains("記下了"))
    }

    func test存檔失敗或不認得的錯誤回沒存成功() {
        let expected = "這筆沒記下：沒存成功，請再試一次。"
        XCTAssertEqual(SiriReply.logFailure(RencanError.saveFailed), expected)
        XCTAssertEqual(SiriReply.logFailure(OtherError()), expected)
    }

    func test記修煉時還沒填身高性別請他先打開app() {
        let text = SiriReply.logFailure(RencanError.profileMissing)
        XCTAssertEqual(text, "還沒填身高和性別，先打開人蔘修煉填一下。")
    }

    func test每一種錯誤的回覆都不夾阿拉伯數字() {
        let digits: ClosedRange<Character> = "0"..."9"
        for error in RencanError.allCases {
            let text = SiriReply.logFailure(error)
            XCTAssertFalse(text.contains(where: { digits.contains($0) }), text)
        }
    }
}

/// 問境界（片 H2）。數字從 Digest 拿，跟境界頁同一份。
final class SiriRealmReplyTests: XCTestCase {
    private func reply(
        _ measurements: [MeasurementEntry], lifts: [LiftEntry] = [], sex: Sex? = .male,
        heightCm: Double? = 174
    ) throws -> String {
        let digest = try Digest(
            measurements: measurements, lifts: lifts, heightCm: heightCm, sex: sex,
            today: "2026-03-11"
        )
        return SiriReply.realmStatus(digest)
    }

    func test回境界修為與離下一期還差多少() throws {
        let text = try reply([weighing(70.4, bodyFat: 14.2, on: "2026-03-05")])
        XCTAssertEqual(text, "築基後期，修為 514，離金丹初期還差 286。")
    }

    func test下一期跨大境界時講新境界的名字() throws {
        // 去脂 61.6：FFMI 20.7241，體魄 695（JudgementTests 檔頭）
        let text = try reply([weighing(70, bodyFat: 18, on: "2026-03-05", leanMassKg: 61.6)])
        XCTAssertEqual(text, "築基後期，修為 695，離金丹初期還差 105。")
    }

    func test修為把道行和功法也算進去() throws {
        // 體重 70.4 時 60 公斤深蹲是入門 50；三天道行 30；體魄 514
        let text = try reply([weighing(70.4, bodyFat: 14.2, on: "2025-12-01")], lifts: squatDays(3))
        XCTAssertEqual(text, "築基後期，修為 594，離金丹初期還差 206。")
    }

    func test只記修煉沒量過也回得出境界() throws {
        XCTAssertEqual(try reply([], lifts: squatDays(3)), "築基初期，修為 30，離築基中期還差 30。")
    }

    func test一筆紀錄都沒有回尚未入道() throws {
        XCTAssertEqual(try reply([]), "還沒入道，先量一次體組成。")
    }

    func test一筆紀錄都沒有又沒填身高性別請他先打開app() throws {
        let expected = "還沒填身高和性別，先打開人蔘修煉填一下。"
        XCTAssertEqual(try reply([], heightCm: nil), expected)
        XCTAssertEqual(try reply([], sex: nil), expected)
    }

    func test沒填身高或性別但有紀錄照樣回境界() throws {
        let measurements = [weighing(70.4, bodyFat: 14.2, on: "2026-03-05")]
        let expected = "築基初期，修為 0，離築基中期還差 60。"
        XCTAssertEqual(try reply(measurements, heightCm: nil), expected)
        XCTAssertEqual(try reply(measurements, sex: nil), expected)
    }

    func test體脂24多一句降到20以下體魄才算() throws {
        let text = try reply([weighing(80, bodyFat: 24, on: "2026-03-05")])
        XCTAssertEqual(text, "築基初期，修為 0，離築基中期還差 60。體脂降到 20% 以下，體魄才算進修為。")
    }

    func test以前算過體魄的人體脂超標境界照舊也多那一句() throws {
        let older = weighing(70.4, bodyFat: 14.2, on: "2026-02-05")
        let text = try reply([older, weighing(80, bodyFat: 24, on: "2026-03-05")])
        XCTAssertEqual(text, "築基後期，修為 514，離金丹初期還差 286。體脂降到 20% 以下，體魄才算進修為。")
    }

    func test飛升後期回已是最高的一期() throws {
        // 去脂 325 的 FFMI 超過參考表，體魄封頂 6214；再加 1500 天道行 15000，共 21214
        let top = weighing(400, bodyFat: 11, on: "2026-03-05", leanMassKg: 325)
        let lifts = dailyDates(1500).map { lift(.squat, kg: 60, on: $0) }
        let text = try reply([top], lifts: lifts, heightCm: 180)
        XCTAssertEqual(text, "飛升後期，修為 21214，已經是最高的一期。")
    }

    func test女性的體魄查女性參考表() throws {
        // 身高 160、去脂 46：體魄 2783（FemaleTests 有算式）
        let measurement = weighing(60, bodyFat: 23, on: "2026-03-05", leanMassKg: 46)
        let text = try reply([measurement], sex: .female, heightCm: 160)
        XCTAssertEqual(text, "元嬰初期，修為 2783，離元嬰中期還差 617。")
    }

    func test女性體脂28多一句降到27以下體魄才算() throws {
        let measurement = weighing(60, bodyFat: 28, on: "2026-03-05", leanMassKg: 46)
        let text = try reply([measurement], sex: .female, heightCm: 160)
        XCTAssertEqual(text, "築基初期，修為 0，離築基中期還差 60。體脂降到 27% 以下，體魄才算進修為。")
    }

    func test資料壞掉時回讀不出來與原因() {
        let broken = SiriReply.realmFailure(RencanError.invalidDate)
        XCTAssertEqual(broken, "資料讀不出來：日期寫法不對。")
        let unknown = SiriReply.realmFailure(OtherError())
        XCTAssertEqual(unknown, "資料讀不出來，先打開人蔘修煉看一下。")
    }
}
