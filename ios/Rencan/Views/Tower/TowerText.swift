import Foundation
import RencanCore

/// 妖怪廚房畫面上的字（2026-12-22 改成放置打怪）。打到哪、打多快、還差多少由 RencanCore 決定，
/// 這裡只把結果組成句子。語氣照週報那頁：白話、不用驚嘆號、不催人回來。
/// 能用的詞只有：妖怪廚房、區、層、關主、小怪、靈石、招式、戰力、每秒打掉、洞府、擺設。
/// 戰力就是修為；不用「突破」「晉升」這些境界與宗門已經在用的字。
enum TowerText {
    static let title = "妖怪廚房"
    static let close = "關閉"

    private static let secondsPerMinute: Double = 60
    private static let minutesPerHour = 60
    /// 時間最多寫到這麼長（一千小時），離譜的秒數才不會讓整數轉換當掉。
    private static let maximumShownSeconds: Double = 3_600_000
    /// 數字最多寫到這麼大
    private static let maximumShownNumber: Double = 1e15
    private static let fullPercent: Double = 100

    /// 數字加千分位。
    static func number(_ value: Int) -> String {
        value.formatted()
    }

    /// 傷害與血量：不寫小數，零點幾也寫 1，才不會看起來沒扣血。
    static func number(_ value: Double) -> String {
        guard value.isFinite, value > 0 else { return "0" }
        return number(Int(min(maximumShownNumber, value).rounded(.up)))
    }

    /// 「35 分鐘」「8 小時」「8 小時 20 分鐘」，不到一分鐘算一分鐘。
    static func duration(_ seconds: Double) -> String {
        let safe = seconds.isFinite ? max(0, min(seconds, maximumShownSeconds)) : 0
        let minutes = max(1, Int((safe / secondsPerMinute).rounded(.up)))
        guard minutes >= minutesPerHour else { return "\(minutes) 分鐘" }
        let hours = minutes / minutesPerHour
        let rest = minutes % minutesPerHour
        return rest == 0 ? "\(hours) 小時" : "\(hours) 小時 \(rest) 分鐘"
    }

    /// 「坐馬樁（深蹲）」
    static func moveName(_ move: Move) -> String {
        move.artName + "（" + move.name + "）"
    }

    /// 「灶台 3 層」；第二輪起前面加「第 2 輪」。
    static func place(_ progress: TowerProgress) -> String {
        let zones = TowerTables.zones
        let zone = zones[max(0, min(zones.count - 1, progress.zone))]
        let floor = zone.name + " \(progress.floor + 1) 層"
        return progress.round > 0 ? "第 \(progress.round + 1) 輪 " + floor : floor
    }

    // MARK: 境界頁入口卡

    static let unreadable = "進度讀不出來"
    static let unreadableHint = "點一下，從第一區重新開始。"
    static let unwritable = "這一次的進度沒存進去。"

    /// 「灶台 3 層，每秒打掉 1,240」
    static func entryLine(_ progress: TowerProgress, force: TowerForce) -> String {
        place(progress) + "，" + perSecondCaption + " " + number(force.damagePerSecond(against: nil))
    }

    /// 「你不在的時候打倒 46 隻，靈石 +820」
    static func entryReturn(_ run: TowerRun) -> String {
        "你不在的時候打倒 \(number(run.kills)) 隻，靈石 +\(number(run.stones))"
    }

    // MARK: 記一筆表單的刻度尺

    /// 「升階後戰力 +150」
    static func nextAttack(_ points: Int) -> String {
        "升階後戰力 +\(number(points))"
    }
}

// MARK: 戰場

extension TowerText {
    static let back = "回境界頁"
    static let perSecondCaption = "每秒打掉"
    static let upgradeButton = "升招式"
    static let logButton = "記修煉"
    static let retryBoss = "再打一次關主"
    static let bossSign = "關主來了"
    static let untrained = "還沒練"
    static let shopTitle = "洞府"

    static var bossLimit: String {
        let seconds = Int(Double(TowerTables.bossBeats) * TowerTables.beatSeconds)
        return "限時 \(seconds) 秒"
    }

    /// 「怕推，傷害兩倍」
    static func weakness(_ group: MoveGroup) -> String {
        "怕" + group.rawValue + "，傷害兩倍"
    }

    static func tag(_ target: TowerTarget) -> String {
        target.weakness.map { weakness($0) } ?? bossLimit
    }

    static func level(_ level: Int) -> String {
        "\(level) 級"
    }

    /// 圓鈕上的一個字，一門功法一個；還沒練的寫那一排的第一個字。
    static func glyph(_ group: MoveGroup, move: Move?) -> String {
        move.map { TowerMoves.glyph($0.key) } ?? String(group.rawValue.prefix(1))
    }

    // MARK: 旁白唸的

    static func purseSpoken(_ stones: Int) -> String {
        "靈石 \(number(stones)) 顆，打開洞府"
    }

    static func killsSpoken(_ progress: TowerProgress) -> String {
        "這一層打倒 \(progress.killsInFloor) 隻，滿 \(TowerTables.killsPerFloor) 隻出關主"
    }

    static func targetSpoken(_ target: TowerTarget) -> String {
        "正在打" + target.name + "，" + tag(target)
    }

    static func healthSpoken(_ battle: TowerBattle) -> String {
        "還剩 \(percent(battle.healthFraction)) 的血"
    }

    static let tapHint = "點兩下多打一下"

    static func skillSpoken(_ skill: TowerSkill, current: Move?) -> String {
        guard let current else { return skill.group.rawValue + "，" + untrained }
        return "接下來放" + current.artName + "，" + level(skill.level) + "，看升級"
    }

    /// 剩下幾成血，不到 1% 也寫 1%。
    static func percent(_ share: Double) -> String {
        guard share > 0 else { return "0%" }
        return "\(max(1, Int((min(1, share) * fullPercent).rounded())))%"
    }
}

// MARK: 升招式清單

extension TowerText {
    static let collapse = "收起"
    static let goLog = "去記"
    static let fullLevel = "滿級"
    static let listFootnote = "戰力就是修為，只能靠真的練。靈石只能升招式。"

    /// 「戰力 1,150，每秒打掉 1,530」
    static func listTitle(_ force: TowerForce) -> String {
        let perSecond = number(force.damagePerSecond(against: nil))
        return "戰力 \(number(force.attack))，" + perSecondCaption + " " + perSecond
    }

    /// 「坐馬樁 38 級」「居家」
    static func skillTitle(_ skill: TowerSkill) -> String {
        guard let move = skill.move else { return skill.group.rawValue }
        return move.artName + " " + level(skill.level)
    }

    /// 「圓滿，最高 40 級」；沒練過的寫怎麼學會。
    static func skillDetail(_ skill: TowerSkill) -> String {
        guard let stageName = skill.stageName else {
            return "練一次" + skill.group.rawValue + "的功法就學會"
        }
        return stageName + "，最高 \(skill.levelCap) 級"
    }

    /// 「輪流放坐馬樁、抱鼎樁」；只練一門寫「會放坐馬樁」，沒練過沒有這一行。
    static func rotation(_ skill: TowerSkill) -> String? {
        guard !skill.moves.isEmpty else { return nil }
        let names = skill.moves.map(\.artName).joined(separator: "、")
        return (skill.moves.count > 1 ? "輪流放" : "會放") + names
    }

    /// 升級鈕的兩行字。
    static func upgradeLines(_ upgrade: TowerSkill.Upgrade) -> (title: String, detail: String?) {
        switch upgrade {
        case .ready(let cost), .short(let cost, _):
            return ("升級", number(cost) + " 靈石")
        case .needsStage(let nextStage):
            return ("練到" + nextStage, "再升")
        case .full:
            return (fullLevel, nil)
        case .untrained:
            return (goLog, nil)
        }
    }
}

// MARK: 三張卡

extension TowerText {
    static let keepGoing = "繼續打"
    static let backToMonsters = "先回去打小怪"
    static let returnTitle = "你回來了"
    static let collect = "收下"
    static let killsCaption = "打倒妖怪"
    static let killsUnit = "隻"
    static let stonesCaption = "靈石"
    static let floorsCaption = "往上打了"
    static let floorsUnit = "層"

    static func wonTitle(_ cleared: TowerProgress) -> String {
        let zones = TowerTables.zones
        return "打贏" + zones[max(0, min(zones.count - 1, cleared.zone))].bossName
    }

    /// 「靈石 +60，接著打灶台 4 層。」
    static func wonBody(_ stones: Int, next: TowerProgress) -> String {
        "靈石 +\(number(stones))，接著打" + place(next) + "。"
    }

    static func lostTitle(_ target: TowerTarget) -> String {
        target.name + "跑掉了"
    }

    /// 「時間到，牠還剩 32% 的血。戰力再多 180 就打得贏。」
    static func lostBody(healthLeft: Double, hint: TowerBossHint) -> String {
        let left = "時間到，牠還剩 " + percent(healthLeft) + " 的血。"
        return left + "戰力再多 \(number(hint.attackNeeded)) 就打得贏。"
    }

    /// 「最快的一步：坐馬樁（深蹲）的估計 1RM 再多 3 公斤就到化境，戰力加 250。」
    static func stepLine(_ step: TowerMoveStep) -> String {
        let gain = "就到" + step.nextLevelName + "，戰力加 \(number(step.points))。"
        return "最快的一步：" + moveName(step.move) + stepGap(step) + gain
    }

    static let upgradeToo = "靈石也夠升招式了。"

    private static func stepGap(_ step: TowerMoveStep) -> String {
        if let kgNeeded = step.kgNeeded { return "的估計 1RM 再多 \(kgNeeded) 公斤" }
        guard let count = step.countNeeded else { return "再練一點" }
        return step.move.unit == .seconds ? "再多撐 \(count) 秒" : "再多做 \(count) 下"
    }

    /// 「離開 9 小時」
    static func awayLine(_ run: TowerRun) -> String {
        "離開 " + duration(run.awaySeconds)
    }

    /// 「最多幫你算 17 小時，累計修煉越多天越久。」；到頂了就不寫後半句。
    static func capLine(trainDays: Int) -> String {
        let cap = TowerTables.seclusionHours(trainDays: trainDays)
        let lead = "最多幫你算 \(cap) 小時"
        guard cap < TowerTables.seclusionMaximumHours else { return lead + "。" }
        return lead + "，累計修煉越多天越久。"
    }

    static func gained(_ stones: Int) -> String {
        "+" + number(stones)
    }
}

// MARK: 洞府

extension TowerText {
    static let owned = "已擺上"
    static let buyFailed = "沒換成，再試一次。"

    /// 「靈石 2,600」
    static func stones(_ count: Int) -> String {
        "靈石 " + number(count)
    }

    /// 「1,000 顆」
    static func price(_ decor: TowerDecor) -> String {
        number(decor.price) + " 顆"
    }

    /// 「用 1,000 顆靈石換」
    static func buy(_ decor: TowerDecor) -> String {
        "用 \(number(decor.price)) 顆靈石換"
    }

    /// 「還差 120 顆」
    static func missing(_ count: Int) -> String {
        "還差 \(number(count)) 顆"
    }
}
