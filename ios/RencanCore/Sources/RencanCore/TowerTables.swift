import Foundation

// 妖怪廚房的表與數值。2026-12-20 是慢速爬塔，2026-12-22 改成放置打怪。
// 數值是 .vibe/tools/tower_sim.py 用假資料跑一年調出來的，要改先改那邊重跑，再改這裡。
// 只讀修為、修煉天數、練了幾組，修為規則一條都不改。
// 戰力就是修為，只管打小怪；關主只吃大招，練幾組就有幾發（TowerCharges.swift）。靈石只換擺設。

/// 一種小怪。
public struct TowerMonster: Equatable {
    /// 圖鑑與圖檔用的代號（m11 是第 1 區第 1 種）。
    public let code: String
    public let name: String
}

/// 一區：三種小怪輪著出，每一層最後是這一區的關主。
public struct TowerZone: Equatable {
    /// 第幾區，從 0 起。
    public let index: Int
    public let name: String
    public let monsters: [TowerMonster]
    public let bossCode: String
    public let bossName: String

    /// 畫面上寫的「第幾區」，從 1 起。
    public var number: Int { index + 1 }
}

/// 一件洞府擺設：只能用靈石換，不影響傷害。
public struct TowerDecor: Equatable {
    public let code: String
    public let name: String
    public let price: Int
}

public enum TowerTables {
    /// 一區幾層；一層打倒幾隻小怪之後出關主。
    public static let floorsPerZone = 10
    public static let killsPerFloor = 10
    /// 一拍幾秒。整場戰鬥照拍子走。
    public static let beatSeconds: Double = 0.1
    /// 關主有幾格血。一發大招一格，打中弱點 weaknessCells 格。
    public static let bossCells = 20
    public static let weaknessCells = 2
    /// 同一天最多拿幾發；最近幾天（含今天）的紀錄算數。
    public static let dailyCharges = 12
    public static let chargeDays = 7
    /// 關主掉下來、大招丟完關主躲起來、換下一隻小怪，各停幾拍。
    public static let entranceBeats = 15
    public static let bossLeaveBeats = 15
    public static let respawnBeats = 5
    /// 戰力最少算這麼多（一個修煉日的道行），修為 0 的人也打得動。
    public static let minimumAttack = Tables.pointsPerTrainDay
    /// 每一區第一層的小怪，戰力要多少才會在 monsterSeconds 秒打倒；同一區裡一層一層等比例往上，
    /// 最後一格是第二輪的起點。第二輪起每一層多 2%。
    public static let zoneEntryDamage: [Double] = [10, 250, 650, 1250, 2200, 3500, 4800]
    public static let nextRoundGrowth = 1.02
    public static let monsterSeconds = 6.5
    /// 小怪最多撐幾秒：關主靠大招打，戰力低的人也會走到後面，不能卡在小怪上。
    public static let monsterMaximumSeconds: Double = 12
    /// 點一下妖怪，打掉戰力的幾成。
    public static let tapShare = 0.1
    /// 離線上限（小時）：8 小時起，每 10 個修煉日加 1 小時，最多 24 小時。
    public static let seclusionBaseHours = 8
    public static let seclusionTrainDaysPerHour = 10
    public static let seclusionMaximumHours = 24
    public static let secondsPerHour: Double = 3600
    /// 每一區打倒一隻小怪給幾顆靈石，每多一輪再多 16 顆；關主給 bossStoneKills 隻的份。
    /// 越後面一隻打越久，給的要多得夠，往上走每小時的靈石才不會變少。
    public static let stonesPerKill = [1, 3, 6, 12, 14, 16]
    public static let stonesPerRound = 16
    public static let bossStoneKills = 10
    /// 離開這麼久（含）以上再回來，才出「你回來了」。
    public static let returnReportMinimumSeconds: Double = 1800

    public static let zones = [zone0, zone1, zone2, zone3, zone4, zone5]
    public static var zoneCount: Int { zones.count }
    /// 十件擺設，由便宜到貴。價格：普通人第一週換到兩件，一年換到九件左右。
    public static let decor = cheapDecor + middleDecor + dearDecor

    /// 一輪有幾層。
    public static var floorsPerRound: Int { zoneCount * floorsPerZone }

    /// 從頭數下來第 index 層（0 起，60 是第二輪第一層）的小怪，戰力多少會在 monsterSeconds 秒打倒。
    static func requiredDamage(floorIndex index: Int) -> Double {
        let floor = max(0, index)
        guard floor < floorsPerRound else {
            let extra = Double(floor - floorsPerRound)
            return zoneEntryDamage[zoneCount] * pow(nextRoundGrowth, extra)
        }
        let zone = floor / floorsPerZone
        let share = Double(floor % floorsPerZone) / Double(floorsPerZone)
        let entry = zoneEntryDamage[zone]
        return entry * pow(zoneEntryDamage[zone + 1] / entry, share)
    }

    /// 這一層的小怪有多少血；照戰力封頂，一隻最多打 monsterMaximumSeconds 秒。
    public static func monsterHealth(floorIndex index: Int, attack: Int) -> Double {
        let table = requiredDamage(floorIndex: index) * monsterSeconds
        return min(table, Double(max(minimumAttack, attack)) * monsterMaximumSeconds)
    }

    /// 這一層的關主怕哪一排，一層換一排輪著來。
    public static func bossWeakness(floorIndex index: Int) -> MoveGroup {
        bossWeaknesses[max(0, index) % bossWeaknesses.count]
    }

    private static let bossWeaknesses: [MoveGroup] = [.pull, .legs, .push, .home]

    /// 打倒一隻小怪給幾顆靈石。
    public static func stones(zone: Int, round: Int) -> Int {
        stonesPerKill[clampedZone(zone)] + stonesPerRound * max(0, round)
    }

    /// 1.2（56）的升招式：從 level 級升到下一級花 40 × 級數三次方，最高 50 級。
    /// 規則拿掉了，只留著算要退多少靈石。
    private static let oldUpgradeCostBase = 40
    private static let oldHighestLevel = 50

    /// 舊存檔把一招升到 level 級，一共花掉幾顆靈石。
    static func upgradeRefund(level: Int) -> Int {
        let paid = max(1, min(oldHighestLevel, level))
        return (1..<paid).reduce(0) { $0 + oldUpgradeCostBase * $1 * $1 * $1 }
    }

    /// 離線最多算幾小時。
    public static func seclusionHours(trainDays: Int) -> Int {
        let bonus = max(0, trainDays) / seclusionTrainDaysPerHour
        return min(seclusionMaximumHours, seclusionBaseHours + bonus)
    }

    /// 區的序號夾在表裡，壞掉的存檔才不會查表查出界。
    static func clampedZone(_ zone: Int) -> Int {
        max(0, min(zones.count - 1, zone))
    }

    private static let zone0 = zone(
        0, place: ("柴房", "破掃帚精"),
        first: "一窩飯粒精",
        second: "硬殼核桃怪",
        third: "滾來滾去的豆子精"
    )
    private static let zone1 = zone(
        1, place: ("洗菜池", "水缸大王"),
        first: "厚皮冬瓜怪",
        second: "滑溜溜的泥鰍精",
        third: "帶刺的小黃瓜妖"
    )
    private static let zone2 = zone(
        2, place: ("砧板台", "菜刀將軍"),
        first: "亂跳的蝦兵",
        second: "嗆人的洋蔥妖",
        third: "一排蒜頭小兵"
    )
    private static let zone3 = zone(
        3, place: ("灶台", "鐵鍋大王"),
        first: "噴火的辣椒妖",
        second: "一鍋爆米花精",
        third: "鐵板牛排怪"
    )
    private static let zone4 = zone(
        4, place: ("蒸籠間", "蒸籠塔主"),
        first: "一籠小籠包精",
        second: "滑溜溜的湯圓",
        third: "燙嘴的饅頭妖"
    )
    private static let zone5 = zone(
        5, place: ("醬缸窖", "醬缸老祖"),
        first: "老甕醬菜怪",
        second: "帶刺的榴槤妖",
        third: "一串花椒精"
    )

    private static let cheapDecor = [decor(1, "蒲團", 10_000), decor(2, "小香爐", 30_000)]
    private static let middleDecor = lowerMiddleDecor + upperMiddleDecor
    private static let lowerMiddleDecor = [decor(3, "靈芝盆栽", 120_000), decor(4, "茶几", 240_000)]
    private static let upperMiddleDecor = [decor(5, "紙燈籠", 500_000), decor(6, "書卷架", 1_000_000)]
    private static let dearDecor = upperDecor + topDecor
    private static let upperDecor = [decor(7, "葫蘆", 1_800_000), decor(8, "屏風", 2_500_000)]
    private static let topDecor = [decor(9, "煉丹爐", 3_500_000), decor(10, "聚靈陣石", 6_000_000)]


    private static func zone(
        _ index: Int, place: (name: String, boss: String), first: String, second: String,
        third: String
    ) -> TowerZone {
        let monsters = [first, second, third].enumerated().map { slot, name in
            TowerMonster(code: "m" + String(index + 1) + String(slot + 1), name: name)
        }
        return TowerZone(
            index: index, name: place.name, monsters: monsters, bossCode: "b" + String(index + 1),
            bossName: place.boss
        )
    }

    /// 代號補成兩位數（d01 到 d10），圖檔名照這個排。
    private static func decor(_ number: Int, _ name: String, _ price: Int) -> TowerDecor {
        let digits = number < twoDigits ? "0" + String(number) : String(number)
        return TowerDecor(code: "d" + digits, name: name, price: price)
    }

    private static let twoDigits = 10
}
