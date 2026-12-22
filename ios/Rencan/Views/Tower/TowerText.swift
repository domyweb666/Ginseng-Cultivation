import Foundation
import RencanCore

/// 妖怪廚房畫面上的字（2026-12-22 改成放置打怪，同一天再改成練幾組就有幾發大招）。
/// 打到哪、還有幾發、關主怕什麼由 RencanCore 決定，
/// 這裡只把結果組成句子。語氣照週報那頁：白話、不用驚嘆號、不催人回來。
/// 能用的詞只有：妖怪廚房、區、層、關主、小怪、靈石、大招、發、格、戰力、洞府、擺設。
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

    /// 「灶台 3 層」；第二輪起前面加「第 2 輪」。
    static func place(_ progress: TowerProgress) -> String {
        let floor = zone(of: progress).name + " \(progress.floor + 1) 層"
        return progress.round > 0 ? "第 \(progress.round + 1) 輪 " + floor : floor
    }

    // MARK: 存檔出了事

    static let unreadable = "進度讀不出來"
    static let unreadableHint = "要玩的話，得從第一區重新開始。"
    static let restart = "重新開始"
    static let keepForNow = "先不要"
    static let unwritable = "妖怪廚房這一次的進度沒存進去。"

    // MARK: 記一筆表單的刻度尺

    /// 「升階後戰力 +150」
    static func nextAttack(_ points: Int) -> String {
        "升階後戰力 +\(number(points))"
    }
}

// MARK: 戰場

extension TowerText {
    static let back = "返回"
    static let logButton = "記修煉"
    static let bossSign = "關主來了"
    static let shopTitle = "洞府"

    static func bossName(_ progress: TowerProgress) -> String {
        zone(of: progress).bossName
    }

    static func zone(of progress: TowerProgress) -> TowerZone {
        let zones = TowerTables.zones
        return zones[max(0, min(zones.count - 1, progress.zone))]
    }

    /// 「怕拉」
    static func fears(_ progress: TowerProgress) -> String {
        "怕" + progress.bossWeakness.rawValue
    }

    /// 「怕拉，一發兩格」
    static func weakness(_ progress: TowerProgress) -> String {
        fears(progress) + "，一發兩格"
    }

    /// 「還剩 7 格」
    static func cellsLeft(_ cells: Int) -> String {
        "還剩 \(cells) 格"
    }

    /// 打小怪時上面那一塊：「再打 3 隻就遇到鐵鍋大王，牠怕拉」「鐵鍋大王躲著，還剩 7 格，怕拉」
    static func hunt(_ progress: TowerProgress) -> String {
        let name = bossName(progress)
        guard !progress.isBossReady else {
            return name + "躲著，" + cellsLeft(progress.bossCells) + "，" + fears(progress)
        }
        let left = max(1, TowerTables.killsPerFloor - progress.killsInFloor)
        return "再打 \(left) 隻就遇到" + name + "，牠" + fears(progress)
    }

    // MARK: 大招

    /// 圓鈕上的一個字，一門功法一個；沒有大招的寫那一排的第一個字。
    static func glyph(_ group: MoveGroup, move: Move?) -> String {
        move.map { TowerMoves.glyph($0.key) } ?? String(group.rawValue.prefix(1))
    }

    /// 圓鈕下面：接下來丟哪一招；沒有的寫「練腿就有」。
    static func caption(_ slot: TowerSlot) -> String {
        slot.next?.artName ?? "練" + slot.group.rawValue + "就有"
    }

    /// 圓鈕上面那一行提示。關主出來、已經丟過一發就不用再教，是空的。
    static func tip(_ progress: TowerProgress, isBoss: Bool, roomToday: Int) -> String {
        guard progress.chargeTotal > 0 else {
            return roomToday > 0 ? "記一次修煉，練幾組就有幾發大招" : "今天的大招拿滿了，明天練完再補"
        }
        guard isBoss else {
            return progress.isBossReady ? "打完這一隻，關主就出來" : "大招留著，等關主出來"
        }
        return progress.bossHits.isEmpty ? "點圓圈，把大招丟出去" : ""
    }

    static let weakHit = "弱點！"

    /// 「−2 格」
    static func lostCells(_ cells: Int) -> String {
        "−\(cells) 格"
    }

    /// 分頁列與圓鈕右上角的數字，太多就寫 99。
    static func badge(_ count: Int) -> String {
        String(min(maximumBadge, count))
    }

    private static let maximumBadge = 99

    /// 記完一筆的小提示後面多這半句。
    static func gainedCharges(_ count: Int) -> String {
        "，大招多 \(count) 發"
    }

    // MARK: 旁白唸的

    /// 「還有 5 發大招」
    static func chargesSpoken(_ count: Int) -> String {
        "還有 \(count) 發大招"
    }

    static func purseSpoken(_ stones: Int) -> String {
        "靈石 \(number(stones)) 顆，打開洞府"
    }

    static func targetSpoken(_ target: TowerTarget, progress: TowerProgress) -> String {
        let lead = "正在打" + target.name
        return target.isBoss ? lead + "，" + weakness(progress) : lead
    }

    static func healthSpoken(_ battle: TowerBattle) -> String {
        "還剩 \(percent(battle.healthFraction)) 的血"
    }

    static let tapHint = "點兩下多打一下"
    static let bossHint = "用下面的圓圈丟大招"

    /// 「丟推山掌，推還有 3 發」「推沒有大招，練推就有」
    static func slotSpoken(_ slot: TowerSlot) -> String {
        guard let next = slot.next else {
            return slot.group.rawValue + "沒有大招，" + caption(slot)
        }
        return "丟" + next.artName + "，" + slot.group.rawValue + "還有 \(slot.count) 發"
    }

    /// 剩下幾成血，不到 1% 也寫 1%。
    static func percent(_ share: Double) -> String {
        guard share > 0 else { return "0%" }
        return "\(max(1, Int((min(1, share) * fullPercent).rounded())))%"
    }
}

// MARK: 兩張卡

extension TowerText {
    static let wonNote = "是你這幾組打倒的"
    static let returnTitle = "你回來了"
    static let collect = "收下"
    static let killsCaption = "打倒妖怪"
    static let killsUnit = "隻"
    static let stonesCaption = "靈石"

    /// 「鐵鍋大王倒了」
    static func wonTitle(_ cleared: TowerProgress) -> String {
        bossName(cleared) + "倒了"
    }

    /// 「4 組」
    static func setCount(_ count: Int) -> String {
        "\(count) 組"
    }

    /// 「下一隻蒸籠塔主，怕腿」
    static func nextBoss(_ progress: TowerProgress) -> String {
        "下一隻" + bossName(progress) + "，" + fears(progress)
    }

    static func leftForNext(_ charges: Int) -> String {
        charges > 0 ? "還有 \(charges) 發，留給牠" : "下次練完再來"
    }

    static func collectStones(_ stones: Int) -> String {
        collect + " " + number(stones) + " 顆靈石"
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
