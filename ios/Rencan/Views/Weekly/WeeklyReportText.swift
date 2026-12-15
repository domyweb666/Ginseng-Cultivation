import Foundation
import RencanCore

/// 週報畫面上的字（2026-12-15，多米選設計 A）。這週算出了什麼由 RencanCore 的 WeeklyReporter 決定，
/// 這裡只把結果組成句子。語氣照成就那頁：白話、不用驚嘆號、不誇人；
/// 停了一陣子的人只寫上次是哪一天，不算空了幾週。
enum WeeklyReportText {
    static let pageTitle = "週報"
    static let empty = "記下第一筆修煉，下週一就有第一份週報。"
    static let findingTitle = "這週發現"
    static let nextStepTitle = "下週一件事"
    static let logButton = "記一筆"
    static let realmHint = "回境界頁"
    static let dayUnit = "天"
    static let moveUnit = "門"
    /// 數字格地方小，單位寫 kg；句子裡一律寫「公斤」。
    static let kgUnit = "kg"
    static let trainDaysCaption = "練了幾天"
    static let moveCountCaption = "碰到的功法"
    static let noGainValue = "—"
    static let noGainCaption = "這週沒破紀錄"

    /// 「多加一點」加多少：跟記一筆表單加減鈕走一格一樣（LiftFieldsView 的 kgStep）。
    private static let addStepKg: Double = 2.5
    /// 畫面上的日期區間用短橫，旁白唸「到」。
    private static let rangeDash = " – "
    private static let rangeSpoken = " 到 "
    /// 「週報」和日期中間的全形空白。
    private static let titleGap = "　"

    /// 「停滿 21 天再回來記一筆，會拿到「出關」。」天數跟出關的規則同一個數字。
    static var returnHint: String {
        "停滿 \(Tables.returnGapDays) 天再回來記一筆，會拿到「出關」。"
    }

    // MARK: 頁首

    /// 「週報　12 月 8 日 – 14 日」
    static func weekLine(_ report: WeeklyReport, today: String) -> String {
        pageTitle + titleGap + weekRange(report, today: today, dash: rangeDash)
    }

    static func weekSpoken(_ report: WeeklyReport, today: String) -> String {
        pageTitle + "，" + weekRange(report, today: today, dash: rangeSpoken)
    }

    /// 同一個月只寫一次月份：「12 月 8 日 – 14 日」；跨月寫全：「12 月 29 日 – 1 月 4 日」。
    private static func weekRange(_ report: WeeklyReport, today: String, dash: String) -> String {
        let start = DayStamp.monthDay(report.weekStart, today: today)
        let isSameMonth = report.weekStart.prefix(7) == report.weekEnd.prefix(7)
        guard isSameMonth, let endDay = Int(report.weekEnd.suffix(2)) else {
            return start + dash + DayStamp.monthDay(report.weekEnd, today: today)
        }
        return start + dash + "\(endDay) 日"
    }

    /// 大標那一句結論。
    static func headline(_ report: WeeklyReport) -> String {
        switch report.kind {
        case .full:
            return "這週" + fullConclusion(report.finding)
        case .short:
            return "這週練了 \(report.trainDays) 次，" + shortConclusion(report.finding)
        case .comeback:
            return "這週沒練到。"
        }
    }

    private static func fullConclusion(_ finding: WeeklyFinding) -> String {
        switch finding {
        case .records(let gains):
            guard let first = gains.first else { return "破了紀錄。" }
            return "破了紀錄，\(first.move.name)往上了。"
        case .untouched(let move, _):
            return "練得穩，\(move.name)很久沒碰了。"
        case .unbalanced(let push, let pull):
            return "練得穩，\(fewerSide(push: push, pull: pull))的練得少。"
        case .steady:
            return "練得穩，數字都守住了。"
        }
    }

    private static func shortConclusion(_ finding: WeeklyFinding) -> String {
        guard case .records(let gains) = finding, let first = gains.first else {
            return "有練就有算。"
        }
        return "\(first.move.name)還破了紀錄。"
    }

    /// 推、拉哪一邊記得少。筆數是 RencanCore 數好的，這裡只挑出少的那個字。
    private static func fewerSide(push: Int, pull: Int) -> String {
        push < pull ? MoveGroup.push.rawValue : MoveGroup.pull.rawValue
    }

    // MARK: 三格數字

    static func previousDays(_ report: WeeklyReport) -> String {
        "上週 \(report.previousTrainDays) 天"
    }

    /// 「+5」「+2.5」
    static func gainValue(_ gain: WeeklyGain) -> String {
        "+" + LiftText.kg(gain.gainKg)
    }

    static func gainCaption(_ gain: WeeklyGain) -> String {
        gain.move.name + "推估最大"
    }

    /// 「100 → 105」
    static func gainRange(_ gain: WeeklyGain) -> String {
        LiftText.kg(gain.previousBestKg) + " → " + LiftText.kg(gain.weekBestKg)
    }

    /// 破紀錄清單的一列右邊：「+5 kg」
    static func gainLine(_ gain: WeeklyGain) -> String {
        gainValue(gain) + " " + kgUnit
    }

    // MARK: 這週發現

    /// 卡上粗體那一句。
    static func findingLead(_ finding: WeeklyFinding) -> String {
        switch finding {
        case .records(let gains):
            guard gains.count == 1, let only = gains.first else {
                return "\(gains.count) 門功法破了紀錄。"
            }
            return "\(only.move.name)破了紀錄。"
        case .untouched(let move, _):
            return "\(move.name)很久沒碰了。"
        case .unbalanced(let push, let pull):
            return "\(fewerSide(push: push, pull: pull))的練得少。"
        case .steady:
            return "數字都守住了。"
        }
    }

    /// 粗體下面那一句說明。破紀錄的不寫句子，畫面直接列出每一門（gainLine）。
    static func findingDetail(_ finding: WeeklyFinding, today: String) -> String? {
        switch finding {
        case .records:
            return nil
        case .untouched(let move, let lastLift):
            return "\(move.name)上次是 \(DayStamp.monthDay(lastLift.date, today: today))。"
        case .unbalanced(let push, let pull):
            return "推的記了 \(push) 筆，拉的 \(pull) 筆。"
        case .steady:
            return "每一門都跟之前差不多。"
        }
    }

    // MARK: 下週一件事

    static func nextStep(_ step: WeeklyNextStep) -> String {
        switch step {
        case .holdWeight(let lift):
            let move = findMove(lift)
            return name(move) + " " + amount(lift, move: move) + "再做一次，站穩了再加。"
        case .resume(let move, let lastLift):
            return "挑一天把\(move.name)排回來，從上次的 \(amount(lastLift, move: move)) 開始。"
        case .tryGroup(let group):
            return "挑一門\(group.rawValue)的功法試試看。"
        case .addLittle(let lift):
            return addLittle(lift)
        }
    }

    /// 居家沒有重量可以加，棒式加的是秒數。
    private static func addLittle(_ lift: LiftEntry) -> String {
        let move = findMove(lift)
        if move?.unit == .reps { return name(move) + "下次多做一下。" }
        if move?.unit == .seconds { return name(move) + "下次多撐幾秒。" }
        return name(move) + "下次多加 \(LiftText.kg(addStepKg)) 公斤，或多做一下。"
    }

    /// 只練了一兩天那種週報，大數字旁邊那一句：有破紀錄寫那一筆，沒有就寫下週那件事那門上次的數字。
    static func shortNote(_ report: WeeklyReport) -> String? {
        if let gain = report.topGain {
            let range = LiftText.kg(gain.previousBestKg) + " 到 " + LiftText.kg(gain.weekBestKg)
            return gain.move.name + "推估最大從 " + range + " 公斤。"
        }
        guard let lift = report.nextStep.flatMap(stepLift) else { return nil }
        let move = findMove(lift)
        return name(move) + "上次是 " + amount(lift, move: move) + "。"
    }

    private static func stepLift(_ step: WeeklyNextStep) -> LiftEntry? {
        switch step {
        case .holdWeight(let lift), .addLittle(let lift):
            return lift
        case .resume(_, let lastLift):
            return lastLift
        case .tryGroup:
            return nil
        }
    }

    // MARK: 回來那週

    /// 「上次是 12 月 1 日。數字都幫你記著，回來那天從這裡接，先輕一點：」，下面接每門一列。
    static func comebackIntro(_ report: WeeklyReport, today: String) -> String {
        let last = report.lastTrainedDate.map {
            "上次是 \(DayStamp.monthDay($0, today: today))。"
        }
        let tail = report.comeback.isEmpty ? "回來那天從這裡接。" : "回來那天從這裡接，先輕一點："
        return (last ?? "") + "數字都幫你記著，" + tail
    }

    /// 列中間：「上次 60 × 5」
    static func comebackLast(_ item: ComebackItem) -> String {
        "上次 " + compact(kg: item.lastLift.kg, count: item.lastLift.reps, move: item.move)
    }

    /// 列右邊：「先做 50 × 5」
    static func comebackSuggest(_ item: ComebackItem) -> String {
        "先做 " + compact(kg: item.suggestedKg, count: item.suggestedCount, move: item.move)
    }

    /// 旁白唸整列，單位寫全。
    static func comebackSpoken(_ item: ComebackItem) -> String {
        let last = amount(kg: item.lastLift.kg, count: item.lastLift.reps, move: item.move)
        let suggest = amount(kg: item.suggestedKg, count: item.suggestedCount, move: item.move)
        return item.move.name + "，上次 " + last + "，先做 " + suggest
    }

    // MARK: 境界那一列

    static func realmSpoken(_ realm: Realm) -> String {
        "境界：" + realm.name + "，" + realm.plainNote
    }

    // MARK: 數字寫法

    private static func findMove(_ lift: LiftEntry) -> Move? {
        Tables.moves.first { $0.key == lift.move }
    }

    /// 功法名一律用動作名（深蹲、臥推），不用招式名。找不到那門（不該發生）時寫泛稱，不寫代號。
    private static func name(_ move: Move?) -> String {
        move?.name ?? "這門功法"
    }

    private static func amount(_ lift: LiftEntry, move: Move?) -> String {
        amount(kg: lift.kg, count: lift.reps, move: move)
    }

    /// 句子裡的寫法，跟今天的修煉清單（LiftText.detail）同一套，只是不寫組數：
    /// 「60 公斤 × 5 下」；引體向上徒手「自重 × 8 下」；居家「20 下」；棒式「60 秒」。
    private static func amount(kg: Double, count: Int, move: Move?) -> String {
        if move?.unit == .reps { return "\(count) 下" }
        if move?.unit == .seconds { return "\(count) 秒" }
        let reps = " × \(count) 下"
        guard move?.usesBodyweight == true else { return "\(LiftText.kg(kg)) 公斤" + reps }
        return (kg == 0 ? "自重" : "自重加 \(LiftText.kg(kg)) 公斤") + reps
    }

    /// 回來那張卡的窄欄位：「60 × 5」「自重 × 8」「20 下」「60 秒」。
    private static func compact(kg: Double, count: Int, move: Move) -> String {
        if move.unit == .reps { return "\(count) 下" }
        if move.unit == .seconds { return "\(count) 秒" }
        guard move.usesBodyweight else { return "\(LiftText.kg(kg)) × \(count)" }
        return (kg == 0 ? "自重" : "自重加 \(LiftText.kg(kg))") + " × \(count)"
    }
}
