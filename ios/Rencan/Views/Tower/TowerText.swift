import Foundation
import RencanCore

/// 打關主的畫面、遊戲層開關與記一筆表單上的字（2026-12-23 改成練完種下、隔天收成，只剩打關主這一頁）。
/// 園子畫面自己的字在 Views/Garden/GardenText.swift。
/// 打到哪、還有幾發、關主怕什麼由 RencanCore 決定，這裡只把結果組成句子。
/// 語氣照週報那頁：白話、不用驚嘆號、不催人回來。
/// 能用的詞只有：園子、區、層、關主、大招、發、格、土、擺設。
enum TowerText {
    /// 分頁列那一格、設定頁的開關
    static let title = "園子"
    static let hasRipeSpoken = "有小人蔘可以拔了"

    /// 「灶台 3 層」；第二輪起前面加「第 2 輪」。
    static func place(_ progress: TowerProgress) -> String {
        let floor = zone(of: progress).name + " \(progress.floor + 1) 層"
        return progress.round > 0 ? "第 \(progress.round + 1) 輪 " + floor : floor
    }

    // MARK: 存檔出了事

    static let unreadable = "進度讀不出來"
    static let unreadableHint = "要玩的話，園子和關主都得重新開始。修煉紀錄不受影響。"
    static let restart = "重新開始"
    static let keepForNow = "先不要"
    static let unwritable = "園子這一次的進度沒存進去。"
}

// MARK: 戰場

extension TowerText {
    static let back = "返回"
    static let logButton = "記修煉"
    static let sleepButton = "去睡覺"
    static let bossSign = "關主來了"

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

    // MARK: 大招

    /// 圓鈕上的一個字，一門功法一個；沒有大招的寫那一排的第一個字。
    static func glyph(_ group: MoveGroup, move: Move?) -> String {
        move.map { TowerMoves.glyph($0.key) } ?? String(group.rawValue.prefix(1))
    }

    /// 圓鈕下面：接下來丟哪一招；沒有的寫「練腿就有」。
    static func caption(_ slot: TowerSlot) -> String {
        slot.next?.artName ?? "練" + slot.group.rawValue + "就有"
    }

    /// 圓鈕上面那一行提示。已經丟過一發就不用再教，是空的。
    static func tip(_ progress: TowerProgress, roomToday: Int) -> String {
        guard progress.chargeTotal == 0 else {
            return progress.bossHits.isEmpty ? "點圓圈，把大招丟出去" : ""
        }
        guard roomToday > 0 else { return "今天的大招丟完了，去睡覺吧" }
        let hasTrained = roomToday < TowerTables.dailyCharges
        return hasTrained ? "大招丟完了，去睡覺，或再記一筆" : "記一次修煉，練幾組就有幾發大招"
    }

    static let weakHit = "弱點！"

    /// 「−2 格」
    static func lostCells(_ cells: Int) -> String {
        "−\(cells) 格"
    }

    /// 圓鈕右上角的數字，太多就寫 99。
    static func badge(_ count: Int) -> String {
        String(min(maximumBadge, count))
    }

    private static let maximumBadge = 99

    /// 記完一筆的小提示後面多這半句。
    static func gainedCharges(_ count: Int) -> String {
        "，大招多 \(count) 發"
    }

    // MARK: 旁白唸的

    static func targetSpoken(_ target: TowerTarget, progress: TowerProgress) -> String {
        "正在打" + target.name + "，" + weakness(progress)
    }

    static let bossHint = "用下面的圓圈丟大招"

    /// 「丟推山掌，推還有 3 發」「推沒有大招，練推就有」
    static func slotSpoken(_ slot: TowerSlot) -> String {
        guard let next = slot.next else {
            return slot.group.rawValue + "沒有大招，" + caption(slot)
        }
        return "丟" + next.artName + "，" + slot.group.rawValue + "還有 \(slot.count) 發"
    }
}

// MARK: 打贏的卡

extension TowerText {
    static let wonNote = "是你這幾組打倒的"
    static let collect = "收下"
    static let soilNote = "園子多一種土，會長出不一樣的小人蔘"
    static let decorNote = "擺進園子了"

    /// 「鐵鍋大王倒了」
    static func wonTitle(_ cleared: TowerProgress) -> String {
        bossName(cleared) + "倒了"
    }

    /// 「4 組」
    static func setCount(_ count: Int) -> String {
        "\(count) 組"
    }

    /// 「拿到掃帚土」「拿到蒲團」
    static func gained(_ name: String) -> String {
        "拿到" + name
    }

    /// 「下一隻蒸籠塔主，怕腿」
    static func nextBoss(_ progress: TowerProgress) -> String {
        "下一隻" + bossName(progress) + "，" + fears(progress)
    }

    static func leftForNext(_ charges: Int) -> String {
        charges > 0 ? "還有 \(charges) 發，留給牠" : "下次練完再來"
    }
}
