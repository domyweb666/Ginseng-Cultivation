import Foundation

// 送給人蔘精（AI）的那一小份資料（2026-12-15 多米定 AI 訂閱版，docs/AI訂閱版-規劃-2026-12-15.md 第二節）。
// AI 只負責把事實寫成人話，事實由規則引擎決定，所以這裡只抄週報已經算好的東西，不給原始紀錄全集。
// 白名單：週期、練幾天、上週幾天、碰幾門、破紀錄、這週發現、下週一件事、回來那週的三門與上次哪天、
// 境界名稱與白話那句；追問某一門時另外帶那門最近 8 筆的日期、重量、次數、組數。
// 絕不放：體重、體脂、去脂體重、FFMI、身高、性別、道號，也不放紀錄 id、建立時間、記錄當下的體重快照。
// 引體向上、雙槓撐體的推估 1RM 把體重算在裡面，跟重量、次數一起送就倒推得出體重，
// 所以這兩門破紀錄只送記下來的那一筆，推估的三個數字是 nil。
// 公斤數一律先四捨五入到小數一位：伺服器要檢查信裡每個數字都找得到出處，送出去的就是畫面上的寫法。
// 要加欄位只能改這個檔；AIFactsTests 把整份 JSON 的鍵名逐一對過，多一個鍵測試就紅。

/// 一門功法：名字、功法名、哪一排、紀錄怎麼看。
public struct AIMove: Encodable, Equatable {
    /// 「深蹲」
    public let name: String
    /// 「坐馬樁」
    public let artName: String
    /// 腿、推、拉、居家。
    public let group: String
    /// load 是槓上的重量加次數；reps 是居家做幾下；seconds 是棒式撐幾秒（存在 reps 那一格）。
    public let unit: String
}

/// 一筆修煉，只有日期、重量、次數、組數。
public struct AILift: Encodable, Equatable {
    public let date: String
    /// 槓上的重量；引體向上、雙槓撐體是額外加的重量，徒手是 0。
    public let kg: Double
    /// 棒式是秒數。
    public let reps: Int
    public let sets: Int
}

/// 這週破紀錄的一門。
public struct AIRecord: Encodable, Equatable {
    public let move: AIMove
    /// 這週一以前的最高推估 1RM；引體向上、雙槓撐體是 nil。
    public let previousBestKg: Double?
    /// 這週的最高推估 1RM；引體向上、雙槓撐體是 nil。
    public let weekBestKg: Double?
    /// 兩個數字的差；引體向上、雙槓撐體是 nil。
    public let gainKg: Double?
    /// 這週推估 1RM 最高的那一筆。
    public let lift: AILift
}

/// 這週發現。type 是 records、untouched、unbalanced、steady 其中一個。
public struct AIFinding: Encodable, Equatable {
    public let type: String
    /// untouched：滿 21 天沒碰的那門。
    public let move: AIMove?
    /// untouched：那門最後一筆。
    public let lastLift: AILift?
    /// unbalanced：這週推、拉各記了幾筆。
    public let pushLifts: Int?
    public let pullLifts: Int?
}

/// 下週一件事。type 是 holdWeight、resume、tryGroup、addLittle 其中一個。
public struct AINextStep: Encodable, Equatable {
    public let type: String
    /// resume 的那門；holdWeight、addLittle 是那一筆的那門。
    public let move: AIMove?
    /// holdWeight：破紀錄那筆；resume：上次那筆；addLittle：這週記最多那門的最後一筆。
    public let lift: AILift?
    /// tryGroup：請他試的那一排。
    public let group: String?
}

/// 回來那週（0 天）的一門：上次做到哪、建議從哪開始。
public struct AIComeback: Encodable, Equatable {
    public let move: AIMove
    public let lastLift: AILift
    public let suggestedKg: Double
    public let suggestedCount: Int
}

/// 境界只給名字和白話那句，不給修為點數，也不給算它用的體組成。
public struct AIRealm: Encodable, Equatable {
    /// 「金丹」
    public let name: String
    /// 「看得出有在練」
    public let plainNote: String
}

/// 人蔘精寫信用的整份事實。
public struct AIWeeklyFacts: Encodable, Equatable {
    public let weekStart: String
    public let weekEnd: String
    /// full（3 天以上）、short（1、2 天）、comeback（0 天）。
    public let kind: String
    public let trainDays: Int
    public let previousTrainDays: Int
    public let moveCount: Int
    /// 這週破紀錄的功法，進步多的在前；沒有是 []。
    public let records: [AIRecord]
    public let finding: AIFinding
    /// comeback 那週是 nil，看 comeback 那三門。
    public let nextStep: AINextStep?
    /// 週日（含）以前最後一次修煉的日子。
    public let lastTrainedDate: String?
    public let comeback: [AIComeback]
    public let realm: AIRealm

    /// 欄位照字母排，同一份資料每次寫出來都一樣。
    public func encoded() throws -> Data {
        try AIFacts.sortedJSON(self)
    }
}

/// 追問某一門時帶的事實。
public struct AIMoveFacts: Encodable, Equatable {
    public let move: AIMove
    /// 最近的在前，最多 Tables.aiRecentLiftCount 筆。
    public let recentLifts: [AILift]

    public func encoded() throws -> Data {
        try AIFacts.sortedJSON(self)
    }
}

public enum AIFacts {
    private static let decimalScale = 10.0

    /// 週報整理成送給 AI 的事實。境界由呼叫端照現在的修為給（Formulas.realmOf(points:).realm）。
    /// 週報裡的功法代號查不到（存檔時驗過，不該發生）丟 RencanError.unknownMove。
    public static func weekly(_ report: WeeklyReport, realm: Realm) throws -> AIWeeklyFacts {
        try AIWeeklyFacts(
            weekStart: report.weekStart, weekEnd: report.weekEnd, kind: kindName(report.kind),
            trainDays: report.trainDays, previousTrainDays: report.previousTrainDays,
            moveCount: report.moveCount, records: records(report.finding),
            finding: finding(report.finding), nextStep: report.nextStep.map(nextStep),
            lastTrainedDate: report.lastTrainedDate, comeback: report.comeback.map(comebackItem),
            realm: AIRealm(name: realm.name, plainNote: realm.plainNote)
        )
    }

    /// 追問某一門：那門最近的幾筆，日期新的在前，同一天後記的在前。日期壞掉丟 RencanError.invalidDate。
    public static func moveHistory(_ move: Move, lifts: [LiftEntry]) throws -> AIMoveFacts {
        let ofMove = try lifts.filter { $0.move == move.key }.map { lift in
            let day = try Formulas.dayNumber(of: lift.date)
            return (lift: lift, moment: (day, lift.createdAtMs))
        }
        let newestFirst = ofMove.sorted { $0.moment > $1.moment }.prefix(Tables.aiRecentLiftCount)
        return AIMoveFacts(move: aiMove(move), recentLifts: newestFirst.map { aiLift($0.lift) })
    }

    static func sortedJSON<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(value)
    }

    // MARK: 換成送出去的樣子

    private static func kindName(_ kind: WeeklyReportKind) -> String {
        switch kind {
        case .full: return "full"
        case .short: return "short"
        case .comeback: return "comeback"
        }
    }

    private static func unitName(_ unit: MoveUnit) -> String {
        switch unit {
        case .load: return "load"
        case .reps: return "reps"
        case .seconds: return "seconds"
        }
    }

    private static func aiMove(_ move: Move) -> AIMove {
        AIMove(
            name: move.name, artName: move.artName, group: move.group.rawValue,
            unit: unitName(move.unit)
        )
    }

    private static func aiLift(_ lift: LiftEntry) -> AILift {
        AILift(date: lift.date, kg: rounded(lift.kg), reps: lift.reps, sets: lift.sets)
    }

    /// 四捨五入到小數一位，5 一律進位（跟 Formulas.fmt 同一個寫法）。
    private static func rounded(_ value: Double) -> Double {
        (value * decimalScale + 0.5).rounded(.down) / decimalScale
    }

    private static func records(_ finding: WeeklyFinding) -> [AIRecord] {
        guard case .records(let gains) = finding else { return [] }
        return gains.map(record)
    }

    private static func record(_ gain: WeeklyGain) -> AIRecord {
        let lift = aiLift(gain.lift)
        guard !gain.move.usesBodyweight else {
            return AIRecord(
                move: aiMove(gain.move), previousBestKg: nil, weekBestKg: nil, gainKg: nil,
                lift: lift
            )
        }
        let previous = rounded(gain.previousBestKg)
        let week = rounded(gain.weekBestKg)
        return AIRecord(
            move: aiMove(gain.move), previousBestKg: previous, weekBestKg: week,
            gainKg: rounded(week - previous), lift: lift
        )
    }

    private static func finding(_ finding: WeeklyFinding) -> AIFinding {
        switch finding {
        case .records:
            return AIFinding(
                type: "records", move: nil, lastLift: nil, pushLifts: nil, pullLifts: nil
            )
        case .untouched(let move, let lastLift):
            return AIFinding(
                type: "untouched", move: aiMove(move), lastLift: aiLift(lastLift), pushLifts: nil,
                pullLifts: nil
            )
        case .unbalanced(let push, let pull):
            return AIFinding(
                type: "unbalanced", move: nil, lastLift: nil, pushLifts: push, pullLifts: pull
            )
        case .steady:
            return AIFinding(
                type: "steady", move: nil, lastLift: nil, pushLifts: nil, pullLifts: nil
            )
        }
    }

    private static func nextStep(_ step: WeeklyNextStep) throws -> AINextStep {
        switch step {
        case .holdWeight(let lift):
            return try liftStep("holdWeight", lift: lift)
        case .resume(let move, let lastLift):
            return AINextStep(
                type: "resume", move: aiMove(move), lift: aiLift(lastLift), group: nil
            )
        case .tryGroup(let group):
            return AINextStep(type: "tryGroup", move: nil, lift: nil, group: group.rawValue)
        case .addLittle(let lift):
            return try liftStep("addLittle", lift: lift)
        }
    }

    /// 只帶一筆的兩種：那筆的功法從 Tables.moves 找。
    private static func liftStep(_ type: String, lift: LiftEntry) throws -> AINextStep {
        guard let move = Tables.moves.first(where: { $0.key == lift.move }) else {
            throw RencanError.unknownMove
        }
        return AINextStep(type: type, move: aiMove(move), lift: aiLift(lift), group: nil)
    }

    private static func comebackItem(_ item: ComebackItem) -> AIComeback {
        AIComeback(
            move: aiMove(item.move), lastLift: aiLift(item.lastLift),
            suggestedKg: rounded(item.suggestedKg), suggestedCount: item.suggestedCount
        )
    }
}
