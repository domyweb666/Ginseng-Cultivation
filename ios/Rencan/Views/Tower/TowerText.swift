import Foundation
import RencanCore

/// 妖怪廚房畫面上的字（2026-12-20）。打到哪、還差多少、打得快不快由 RencanCore 的 TowerReporter 決定，
/// 這裡只把結果組成句子。語氣照週報那頁：白話、不用驚嘆號、不催人回來。
/// 能用的詞只有：妖怪廚房、區、層、關主、歷練、閉關、閉關歸來、靈石、洞府、擺設、配招式、同門助戰。
enum TowerText {
    static let title = "妖怪廚房"
    static let close = "關閉"
    static let footnote = "掛機只拿靈石和圖鑑，不會加修為。戰力只能靠真的練。"

    private static let secondsPerMinute: Double = 60
    private static let minutesPerHour = 60
    /// 時間最多寫到這麼長（一千小時），離譜的秒數才不會讓整數轉換當掉。
    private static let maximumShownSeconds: Double = 3_600_000
    /// 離開的時間比真的算進去的多出這麼多秒，才說「超過上限的不算」。
    private static let overCapSlackSeconds: Double = 60

    /// 數字加千分位。
    static func number(_ value: Int) -> String {
        value.formatted()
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

    // MARK: 境界頁入口卡

    static let unreadable = "進度讀不出來"
    static let unreadableHint = "點一下，從第 1 區重新開始。"
    static let unwritable = "這一次的進度沒存進去。"

    /// 「第 3 區 砧板台・第 4 層」「第 3 區關主前歷練」「六區都打完了」
    static func entryLine(_ scene: TowerScene) -> String {
        let zone = "第 \(scene.zone.number) 區"
        switch scene.phase {
        case .clearing:
            return zone + " " + scene.zone.name + "・第 \(scene.floorNumber) 層"
        case .boss:
            return zone + " " + scene.zone.name + "・" + bossFight
        case .waiting:
            return zone + "關主前歷練"
        case .finished:
            return finishedTitle
        }
    }

    /// 「閉關回來：打倒 46 隻，靈石 +820」
    static func entryReturn(_ run: TowerRun) -> String {
        "閉關回來：打倒 \(number(run.kills)) 隻，靈石 +\(number(run.stones))"
    }

    // MARK: 爬塔主畫面

    static let attackCaption = "攻擊（修為）"
    static let sectCaption = "同門助戰"
    static let lineupButton = "配招式"
    static let logButton = "記修煉"
    static let shopTitle = "洞府"
    static let bossFight = "關主戰"
    static let finishedTitle = "六區都打完了"

    /// 「第 3 區・砧板台」
    static func zoneTitle(_ zone: TowerZone) -> String {
        "第 \(zone.number) 區・" + zone.name
    }

    /// 進度格給旁白唸的：「這一區清了 4 層，共 10 層」
    static func floorsSpoken(_ scene: TowerScene) -> String {
        "這一區清了 \(scene.clearedFloors) 層，共 \(TowerTables.floorsPerZone) 層"
    }

    /// 場景卡上妖怪的名字與牠在哪：「亂跳的蝦兵・第 4 層」「菜刀將軍・關主」「一排蒜頭小兵・歷練」
    static func target(_ scene: TowerScene) -> String {
        switch scene.phase {
        case .clearing:
            return scene.targetName + "・第 \(scene.floorNumber) 層"
        case .boss:
            return scene.targetName + "・關主"
        case .waiting, .finished:
            return scene.targetName + "・歷練"
        }
    }

    /// 「怕腿」
    static func weakness(_ group: MoveGroup) -> String {
        "怕" + group.rawValue
    }

    /// 每秒跳出來的數字：「-1,240」
    static func damage(_ perSecond: Int) -> String {
        "-" + number(perSecond)
    }

    /// 「靈石 2,600」
    static func stones(_ count: Int) -> String {
        "靈石 " + number(count)
    }

    /// 狀態卡的標題。
    static func statusTitle(_ scene: TowerScene, hint: TowerGateHint?) -> String {
        switch scene.phase {
        case .clearing:
            return "第 \(scene.floorNumber) 層，共 \(TowerTables.floorsPerZone) 層"
        case .boss:
            return bossFight
        case .waiting:
            guard let hint else { return "第 \(scene.zone.number) 區關主前歷練" }
            return "區尾關主要" + hint.stageLabel
        case .finished:
            return finishedTitle
        }
    }

    /// 狀態卡的內文。floorSeconds 是這一層還要打幾秒（TowerReporter.floorSecondsLeft）。
    static func statusBody(
        _ scene: TowerScene, hint: TowerGateHint?, floorSeconds: Double
    ) -> String {
        switch scene.phase {
        case .clearing:
            return "這一層還要大約 " + duration(floorSeconds) + "。"
        case .boss:
            return scene.targetName + "大約還要 " + duration(scene.secondsLeft) + "。"
        case .waiting:
            guard let hint else { return "" }
            return gateBody(hint)
        case .finished:
            return "後面的區還在蓋。人蔘精留在" + scene.zone.name + "歷練。"
        }
    }

    /// 「修為還差 130：再練 3 天，加上坐馬樁（深蹲）升到大成（還差 12 公斤），就夠了。」
    /// 沒有哪一門可以升階就只寫天數；升了那一階就夠就不寫天數。
    static func gateBody(_ hint: TowerGateHint) -> String {
        let lead = "修為還差 \(number(hint.pointsNeeded))："
        guard let step = hint.moveStep else {
            return lead + "再練 \(hint.trainDaysAlone) 天就夠了。"
        }
        let rise = moveName(step.move) + "升到" + step.nextLevelName + stepGap(step)
        guard hint.trainDaysAfterStep > 0 else { return lead + rise + "，就夠了。" }
        return lead + "再練 \(hint.trainDaysAfterStep) 天，加上" + rise + "，就夠了。"
    }

    private static func stepGap(_ step: TowerMoveStep) -> String {
        if let kgNeeded = step.kgNeeded { return "（還差 \(kgNeeded) 公斤）" }
        guard let count = step.countNeeded else { return "" }
        return step.move.unit == .seconds ? "（再多撐 \(count) 秒）" : "（再多做 \(count) 下）"
    }

    // MARK: 記一筆表單的刻度尺

    /// 「升階後攻擊 +150」
    static func nextAttack(_ points: Int) -> String {
        "升階後攻擊 +\(number(points))"
    }
}

// MARK: 配招式

extension TowerText {
    static let lineupIntro = "每門功法是一招，等級就是你真的練到的等級。四排各帶一招上陣。"
    static let untrainedRow = "還沒練過這一排"
    static let swap = "換招"
    static let lineupDone = "就這樣上陣"
    private static let lineupTail = "帶錯招也打得過，只是慢一點，關主只看境界。"

    /// 「腿・範圍橫掃」
    static func rowCaption(_ group: MoveGroup) -> String {
        switch group {
        case .legs:
            return group.rawValue + "・範圍橫掃"
        case .push:
            return group.rawValue + "・單體爆發"
        case .pull:
            return group.rawValue + "・拉回控制"
        case .home:
            return group.rawValue + "・護盾回復"
        }
    }

    /// 「坐馬樁・大成」；這一排一門都沒練過寫「還沒練過這一排」。
    static func rowMove(_ card: MoveCard?) -> String {
        guard let card else { return untrainedRow }
        return card.move.artName + "・" + card.levelName
    }

    /// 給旁白唸的換招鈕：「腿這一排換招」
    static func swapSpoken(_ group: MoveGroup) -> String {
        group.rawValue + "這一排" + swap
    }

    /// 「第 3 區會遇到」
    static func meets(_ zone: TowerZone) -> String {
        "第 \(zone.number) 區會遇到"
    }

    static func pace(_ pace: TowerPace) -> String {
        switch pace {
        case .slow:
            return "偏慢"
        case .steady:
            return "普通"
        case .smooth:
            return "順"
        case .fast:
            return "很快"
        }
    }

    /// 最下面那一句。slow 是第一種打得偏慢的妖怪（沒有就是 nil），isUntrained 是牠怕的那一排一門都沒練過。
    static func lineupNote(slow: TowerMatchup?, isUntrained: Bool) -> String {
        guard let slow else { return "這一區三種妖怪都打得順。" + lineupTail }
        let row = slow.monster.weakness.rawValue + "這一排"
        let state = isUntrained ? "還沒練過" : "還沒入門"
        return row + state + "，打" + slow.monster.name + "比較慢。" + lineupTail
    }
}

// MARK: 閉關歸來

extension TowerText {
    static let returnTitle = "閉關歸來"
    static let overCap = "超過閉關上限的時間不算"
    static let killsCaption = "打倒妖怪"
    static let killsUnit = "隻"
    static let stonesCaption = "靈石"
    static let newCodesCaption = "新的妖怪圖鑑"
    static let newCodesUnit = "種"
    static let pointsCaption = "修為"
    static let pointsUnchanged = "不變"
    static let recentTitle = "最近的修煉"
    static let collect = "收下"

    /// 「人蔘精閉關了 8 小時」
    static func returnLead(_ run: TowerRun) -> String {
        "人蔘精閉關了 " + duration(run.foughtSeconds)
    }

    /// 離開得比閉關上限久。
    static func isOverCap(_ run: TowerRun) -> Bool {
        run.awaySeconds - run.foughtSeconds >= overCapSlackSeconds
    }

    /// 「+820」
    static func gained(_ stones: Int) -> String {
        "+" + number(stones)
    }

    /// 停在哪那張卡的標題。
    static func stopTitle(_ scene: TowerScene) -> String {
        let zone = "第 \(scene.zone.number) 區"
        switch scene.phase {
        case .clearing:
            return "停在" + zone + "第 \(scene.floorNumber) 層"
        case .boss:
            return "正在打" + zone + "的關主"
        case .waiting:
            return "停在" + zone + "關主前面"
        case .finished:
            return finishedTitle
        }
    }

    /// 停在哪那張卡的內文。
    static func stopBody(_ scene: TowerScene, hint: TowerGateHint?) -> String {
        let place = scene.zone.name
        switch scene.phase {
        case .clearing:
            return "人蔘精還在" + place + "一層一層往上打。"
        case .boss:
            return "修為到了，" + scene.targetName + "打得開了。"
        case .waiting:
            let lead = "小怪都清完了，人蔘精在" + place + "歷練、賺靈石。"
            guard let hint else { return lead }
            return lead + "關主要等你到" + hint.stageLabel + "。"
        case .finished:
            return "後面的區還在蓋。人蔘精留在" + place + "歷練。"
        }
    }

    /// 「12/18 推山掌（臥推）60 公斤 × 5 下 × 3 組」；居家功法照今天的修煉那一列的寫法。
    static func liftLine(_ lift: LiftEntry, today: String) -> String {
        let move = Tables.moves.first { $0.key == lift.move }
        let name = move.map { moveName($0) } ?? lift.move.rawValue
        let detail = LiftText.detail(move: move, kg: lift.kg, reps: lift.reps, sets: lift.sets)
        return DayStamp.short(lift.date, today: today) + " " + name + " " + detail
    }

    /// 「閉關上限 13 小時：基本 8 小時，你練了 92 天，多 5 小時。」
    static func capLine(trainDays: Int) -> String {
        let cap = TowerTables.seclusionHours(trainDays: trainDays)
        let base = TowerTables.seclusionBaseHours
        let lead = "閉關上限 \(cap) 小時：基本 \(base) 小時"
        guard cap > base else {
            return lead + "，每練滿 \(TowerTables.seclusionTrainDaysPerHour) 天多 1 小時。"
        }
        return lead + "，你練了 \(trainDays) 天，多 \(cap - base) 小時。"
    }
}

// MARK: 洞府

extension TowerText {
    static let owned = "已擺上"
    static let buyFailed = "沒換成，再試一次。"

    /// 「300 顆」
    static func price(_ decor: TowerDecor) -> String {
        number(decor.price) + " 顆"
    }

    /// 「用 300 顆靈石換」
    static func buy(_ decor: TowerDecor) -> String {
        "用 \(number(decor.price)) 顆靈石換"
    }

    /// 「還差 120 顆」
    static func missing(_ count: Int) -> String {
        "還差 \(number(count)) 顆"
    }
}
