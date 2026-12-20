import Foundation

// 妖怪廚房（放置爬塔）的表與數值，2026-12-20 多米點頭。
// 數值是 .vibe/tools/tower_sim.py 用假資料跑一年調出來的，要改先改那邊重跑，再改這裡。
// 爬塔只讀修為、功法等級、宗門、修煉天數，修為規則一條都不改；掛機只拿得到靈石（換擺設），
// 攻擊只跟著修為走，所以戰力只能靠真的練。
// 一區對一期：第 1 區是築基初期，第 6 區是金丹後期；關主門檻就是下一期的修為門檻。

/// 一種小怪：怕哪一排功法。
public struct TowerMonster: Equatable {
    /// 圖鑑與圖檔用的代號（m11 是第 1 區第 1 種）。
    public let code: String
    public let name: String
    public let weakness: MoveGroup
}

/// 一區：三種小怪輪著出，區尾一個關主。
public struct TowerZone: Equatable {
    /// 第幾區，從 0 起；也是這一區對到的期別序號（stageRank）。
    public let index: Int
    public let name: String
    public let monsters: [TowerMonster]
    public let bossCode: String
    public let bossName: String

    /// 畫面上寫的「第幾區」，從 1 起。
    public var number: Int { index + 1 }
}

/// 一件洞府擺設：只能用靈石換，不影響戰力。
public struct TowerDecor: Equatable {
    public let code: String
    public let name: String
    public let price: Int
}

public enum TowerTables {
    /// 一區幾層小怪、一層幾隻。
    public static let floorsPerZone = 10
    public static let monstersPerFloor = 5
    /// 攻擊剛好等於這一區的入場門檻、沒帶對招時，清一層要幾秒（45 分鐘）。
    public static let floorSecondsAtEntry: Double = 2700
    /// 修為剛到關主門檻時，關主要打幾秒（10 分鐘）。
    public static let bossSecondsAtGate: Double = 600
    /// 攻擊最少算這麼多（一個修煉日的道行），修為 0 的人也打得動；第 1 區的血量也用它算。
    public static let minimumAttack = Tables.pointsPerTrainDay
    /// 帶對招：那一招每一階快一成（入門 +10% 到化境 +50%）。
    public static let counterBonusPerLevel = 0.1
    /// 同門助戰：宗門每一階快 4%。
    public static let sectBonusPerRank = 0.04
    /// 閉關上限（小時）：8 小時起，每 10 個修煉日加 1 小時，最多 24 小時。
    /// 文件初版的起點是 4 小時，模擬出來一晚清不完一區，改 8。
    public static let seclusionBaseHours = 8
    public static let seclusionTrainDaysPerHour = 10
    public static let seclusionMaximumHours = 24
    public static let secondsPerHour: Double = 3600
    /// 每一區打倒一隻小怪給幾顆靈石；關主給 bossStoneKills 隻的份。
    public static let stonesPerKill = [2, 3, 4, 6, 8, 10]
    public static let bossStoneKills = 10
    /// 離開這麼久（含）以上再回來，才出「閉關歸來」。
    public static let returnReportMinimumSeconds: Double = 1800

    public static let zones = [zone0, zone1, zone2, zone3, zone4, zone5]
    public static var zoneCount: Int { zones.count }
    /// 十件擺設，由便宜到貴。價格：普通人只在修煉日開 app，第 1 週買到第一件、第 7 個月買齊。
    public static let decor = cheapDecor + middleDecor + dearDecor

    /// 這一區的入場修為門檻當攻擊算（第 1 區門檻是 0，用最少攻擊）。
    public static func entryAttack(zone: Int) -> Int {
        max(Tables.stageThresholds[clampedZone(zone)], minimumAttack)
    }

    /// 這一區關主要多少修為才打得開：下一期的門檻。
    public static func gatePoints(zone: Int) -> Int {
        Tables.stageThresholds[clampedZone(zone) + 1]
    }

    public static func monsterHealth(zone: Int) -> Double {
        Double(entryAttack(zone: zone)) * floorSecondsAtEntry / Double(monstersPerFloor)
    }

    public static func bossHealth(zone: Int) -> Double {
        Double(gatePoints(zone: zone)) * bossSecondsAtGate
    }

    /// 閉關最多算幾小時。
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

    private static let cheapDecor = [decor(1, "蒲團", 300), decor(2, "小香爐", 800)]
    private static let middleDecor = lowerMiddleDecor + upperMiddleDecor
    private static let lowerMiddleDecor = [decor(3, "靈芝盆栽", 1500), decor(4, "茶几", 2500)]
    private static let upperMiddleDecor = [decor(5, "紙燈籠", 4000), decor(6, "書卷架", 6000)]
    private static let dearDecor = upperDecor + topDecor
    private static let upperDecor = [decor(7, "葫蘆", 8000), decor(8, "屏風", 10_000)]
    private static let topDecor = [decor(9, "煉丹爐", 13_000), decor(10, "聚靈陣石", 16_000)]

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
