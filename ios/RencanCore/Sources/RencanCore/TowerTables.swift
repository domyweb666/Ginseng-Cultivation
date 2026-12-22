import Foundation

// 關主、擺設與大招的表與數值，2026-12-23 改版：小怪不用打了，偶爾從園子的土裡拔出來（Garden.swift）；
// 靈石也拿掉了，只留著算舊存檔要退多少的表。修為規則一條都不改。
// 關主只吃大招，練幾組就有幾發（TowerCharges.swift）。一年會打倒幾隻看 .vibe/tools/garden_sim.py。

/// 一種小怪。
public struct TowerMonster: Equatable {
    /// 圖鑑與圖檔用的代號（m11 是第 1 區第 1 種）。
    public let code: String
    public let name: String
}

/// 一區：每一層都是這一區的關主；走到過這一區，三種小怪才會偷睡在土裡。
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

/// 一件擺設，放在園子裡：每打倒 5 隻關主送一件，不影響傷害。
public struct TowerDecor: Equatable {
    public let code: String
    public let name: String
}

public enum TowerTables {
    /// 一區幾層，一層一隻關主。
    public static let floorsPerZone = 10
    /// 每打倒幾隻關主送一件擺設。
    public static let bossesPerDecor = 5
    /// 一拍幾秒。整場戰鬥照拍子走。
    public static let beatSeconds: Double = 0.1
    /// 關主有幾格血。一發大招一格，打中弱點 weaknessCells 格。
    public static let bossCells = 20
    public static let weaknessCells = 2
    /// 同一天最多拿幾發；最近幾天（含今天）的紀錄算數。
    public static let dailyCharges = 12
    public static let chargeDays = 7
    /// 關主掉下來、倒下之後換下一隻，各停幾拍。
    public static let entranceBeats = 15
    public static let respawnBeats = 5

    public static let zones = [zone0, zone1, zone2, zone3, zone4, zone5]
    public static var zoneCount: Int { zones.count }
    /// 十件擺設，照送的先後。
    public static let decor = firstDecor + middleDecor + lastDecor

    /// 這一層的關主怕哪一排，一層換一排輪著來。
    public static func bossWeakness(floorIndex index: Int) -> MoveGroup {
        bossWeaknesses[max(0, index) % bossWeaknesses.count]
    }

    private static let bossWeaknesses: [MoveGroup] = [.pull, .legs, .push, .home]

    /// 1.2（56）的升招式：從 level 級升到下一級花 40 × 級數三次方，最高 50 級。
    /// 規則拿掉了，只留著算要退多少靈石。
    private static let oldUpgradeCostBase = 40
    private static let oldHighestLevel = 50

    /// 舊存檔把一招升到 level 級，一共花掉幾顆靈石。
    static func upgradeRefund(level: Int) -> Int {
        let paid = max(1, min(oldHighestLevel, level))
        return (1..<paid).reduce(0) { $0 + oldUpgradeCostBase * $1 * $1 * $1 }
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

    private static let firstDecor = [decor(1, "蒲團"), decor(2, "小香爐"), decor(3, "靈芝盆栽")]
    private static let middleDecor = [decor(4, "茶几"), decor(5, "紙燈籠"), decor(6, "書卷架")]
    private static let lastDecor = [decor(7, "葫蘆"), decor(8, "屏風")] + finalDecor
    private static let finalDecor = [decor(9, "煉丹爐"), decor(10, "聚靈陣石")]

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
    private static func decor(_ number: Int, _ name: String) -> TowerDecor {
        let digits = number < twoDigits ? "0" + String(number) : String(number)
        return TowerDecor(code: "d" + digits, name: name)
    }

    private static let twoDigits = 10
}
