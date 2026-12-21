import Foundation

// 妖怪廚房的表與數值。2026-12-20 是慢速爬塔，2026-12-22 改成放置打怪。
// 數值是 .vibe/tools/tower_sim.py 用假資料跑一年調出來的，要改先改那邊重跑，再改這裡。
// 只讀修為、功法等級、修煉天數，修為規則一條都不改。
// 戰力就是修為；靈石能升招式與換擺設，招式的上限看功法真的練到第幾階。

/// 一種小怪：怕哪一排功法。
public struct TowerMonster: Equatable {
    /// 圖鑑與圖檔用的代號（m11 是第 1 區第 1 種）。
    public let code: String
    public let name: String
    public let weakness: MoveGroup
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
    /// 一拍幾秒。整場戰鬥照拍子走：揮一劍、四招的冷卻、關主限時都是整數拍。
    public static let beatSeconds: Double = 0.1
    /// 四招各隔幾拍放一次。都是 bossBeats 的因數，所以關主戰不管從哪一拍開始，
    /// 限時內每一招放的次數都一樣，打不打得贏算得出來。
    public static let cooldownBeats: [MoveGroup: Int] = [.legs: 30, .push: 50, .pull: 60, .home: 25]
    /// 關主限時 30 秒。
    public static let bossBeats = 300
    /// 關主掉下來、換下一隻小怪，各停幾拍不打。
    public static let entranceBeats = 15
    public static let respawnBeats = 5
    /// 離線整批算的時候，一隻打幾秒用這個當單位往上取整
    public static let settleStepSeconds: Double = 0.5
    /// 戰力最少算這麼多（一個修煉日的道行），修為 0 的人也打得動。
    public static let minimumAttack = Tables.pointsPerTrainDay
    /// 每一區第一層的關主，要每秒打掉多少血才打得贏；同一區裡一層一層等比例往上，
    /// 最後一格是第二輪的起點。第二輪起每一層多 2%。
    public static let zoneEntryDamage: [Double] = [10, 250, 650, 1250, 2200, 3500, 4800]
    public static let nextRoundGrowth = 1.02
    /// 每秒傷害剛好打得贏這一層的關主時，一隻小怪打幾秒（沒打中弱點）。
    public static let monsterSeconds = 6.5
    /// 妖怪怕的那一招，傷害變幾倍；點一下妖怪，打掉戰力的幾成。
    public static let weaknessMultiplier: Double = 2
    public static let tapShare = 0.1
    /// 功法每一階讓招式多升幾級（入門 10 到化境 50）。
    public static let levelsPerStage = 10
    /// 升到下一級 = 40 × 現在級數的三次方。
    public static let upgradeCostBase = 40
    /// 離線上限（小時）：8 小時起，每 10 個修煉日加 1 小時，最多 24 小時。
    public static let seclusionBaseHours = 8
    public static let seclusionTrainDaysPerHour = 10
    public static let seclusionMaximumHours = 24
    public static let secondsPerHour: Double = 3600
    /// 每一區打倒一隻小怪給幾顆靈石，每多一輪再多 10 顆；關主給 bossStoneKills 隻的份。
    public static let stonesPerKill = [2, 3, 4, 6, 8, 10]
    public static let stonesPerRound = 10
    public static let bossStoneKills = 10
    /// 離開這麼久（含）以上再回來，才出「你回來了」。
    public static let returnReportMinimumSeconds: Double = 1800

    public static let zones = [zone0, zone1, zone2, zone3, zone4, zone5]
    public static var zoneCount: Int { zones.count }
    /// 十件擺設，由便宜到貴。價格：普通人第一週換到兩件，一年換到九件左右。
    public static let decor = cheapDecor + middleDecor + dearDecor

    /// 一輪有幾層。
    public static var floorsPerRound: Int { zoneCount * floorsPerZone }

    /// 從頭數下來第 index 層（0 起，60 是第二輪第一層）的關主，要每秒打掉多少血才打得贏。
    public static func requiredDamage(floorIndex index: Int) -> Double {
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

    public static func monsterHealth(floorIndex index: Int) -> Double {
        requiredDamage(floorIndex: index) * monsterSeconds
    }

    public static func bossHealth(floorIndex index: Int) -> Double {
        requiredDamage(floorIndex: index) * Double(bossBeats) * beatSeconds
    }

    /// 打倒一隻小怪給幾顆靈石。
    public static func stones(zone: Int, round: Int) -> Int {
        stonesPerKill[clampedZone(zone)] + stonesPerRound * max(0, round)
    }

    /// 功法練到第幾階，招式最高升到幾級。練過就至少 1 級。
    public static func levelCap(stage: Int) -> Int {
        max(1, stage * levelsPerStage)
    }

    /// 從 level 級升到下一級要幾顆靈石。
    public static func upgradeCost(level: Int) -> Int {
        let base = max(1, min(highestLevel, level))
        return upgradeCostBase * base * base * base
    }

    /// 化境的上限，也是招式最高的一級。
    public static var highestLevel: Int { levelCap(stage: Tables.levelNames.count - 1) }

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
        first: ("一窩飯粒精", .legs),
        second: ("硬殼核桃怪", .push),
        third: ("滾來滾去的豆子精", .pull)
    )
    private static let zone1 = zone(
        1, place: ("洗菜池", "水缸大王"),
        first: ("厚皮冬瓜怪", .push),
        second: ("滑溜溜的泥鰍精", .pull),
        third: ("帶刺的小黃瓜妖", .home)
    )
    private static let zone2 = zone(
        2, place: ("砧板台", "菜刀將軍"),
        first: ("亂跳的蝦兵", .pull),
        second: ("嗆人的洋蔥妖", .home),
        third: ("一排蒜頭小兵", .legs)
    )
    private static let zone3 = zone(
        3, place: ("灶台", "鐵鍋大王"),
        first: ("噴火的辣椒妖", .home),
        second: ("一鍋爆米花精", .legs),
        third: ("鐵板牛排怪", .push)
    )
    private static let zone4 = zone(
        4, place: ("蒸籠間", "蒸籠塔主"),
        first: ("一籠小籠包精", .legs),
        second: ("滑溜溜的湯圓", .pull),
        third: ("燙嘴的饅頭妖", .home)
    )
    private static let zone5 = zone(
        5, place: ("醬缸窖", "醬缸老祖"),
        first: ("老甕醬菜怪", .push),
        second: ("帶刺的榴槤妖", .home),
        third: ("一串花椒精", .legs)
    )

    private static let cheapDecor = [decor(1, "蒲團", 1000), decor(2, "小香爐", 5000)]
    private static let middleDecor = lowerMiddleDecor + upperMiddleDecor
    private static let lowerMiddleDecor = [decor(3, "靈芝盆栽", 15_000), decor(4, "茶几", 40_000)]
    private static let upperMiddleDecor = [decor(5, "紙燈籠", 80_000), decor(6, "書卷架", 150_000)]
    private static let dearDecor = upperDecor + topDecor
    private static let upperDecor = [decor(7, "葫蘆", 250_000), decor(8, "屏風", 400_000)]
    private static let topDecor = [decor(9, "煉丹爐", 600_000), decor(10, "聚靈陣石", 900_000)]

    private typealias Entry = (name: String, weakness: MoveGroup)

    private static func zone(
        _ index: Int, place: (name: String, boss: String), first: Entry, second: Entry,
        third: Entry
    ) -> TowerZone {
        let entries = [first, second, third]
        let monsters = entries.enumerated().map { slot, entry in
            TowerMonster(
                code: "m" + String(index + 1) + String(slot + 1), name: entry.name,
                weakness: entry.weakness
            )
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
