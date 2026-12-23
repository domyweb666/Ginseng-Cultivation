import Foundation

// 園子的表與數值，2026-12-23：練完種下、隔天收成。七種土、十二種身形，湊起來 84 種。
// 機率是 .vibe/tools/garden_sim.py 用假資料跑一年看過的，要改先改那邊重跑，再改這裡。

/// 一種土。打倒那一區的第一隻關主就拿到，太久沒拿到新的也會送。
public struct GardenSoil: Equatable {
    /// 第幾種，從 0 起；圖檔的編號也照這個。
    public let index: Int
    public let name: String
    /// 這種土長出來的，名字前面加哪個字；菜園土不加。
    public let prefix: String
    /// 打倒誰會拿到；菜園土一開始就有，是 nil。
    public let bossName: String?
}

/// 一種身形：練哪一排長哪一種，一排三種。
public struct GardenKind: Equatable {
    public let group: MoveGroup
    /// 這一排的第幾種，從 0 起。
    public let slot: Int
    public let name: String

    /// 圖檔與 garden.json 用的代號，例如 legs0。MoveGroup 的 rawValue 是中文，不能拿來當檔名。
    public var code: String {
        switch group {
        case .legs: return "legs" + String(slot)
        case .push: return "push" + String(slot)
        case .pull: return "pull" + String(slot)
        case .home: return "home" + String(slot)
        }
    }
}

public enum GardenTables {
    /// 前一天練的，早上幾點以後可以拔。
    public static let ripeHour = 5
    /// 最近幾天（含今天）練的才會長，跟大招補發的天數一樣。
    public static let keepDays = 7
    /// 有幾種臉。
    public static let faceCount = 4
    /// 一排有幾種身形。
    public static let kindsPerGroup = 3
    /// 一百次裡有幾次是金的；破紀錄那天一定是金的，不看這個。
    public static let goldPercent = 6
    /// 拔過這麼多隻之後，下一隻（第 4 隻）是偷睡的小怪；再之後一百次裡有 monsterPercent 次。
    public static let picksBeforeMonster = 3
    public static let monsterPercent = 10
    /// 連續拔這麼多隻都沒拿到新的土，就送一種：練得少的人才不會好幾個月都拔到一樣的。
    public static let picksPerGiftSoil = 12
    /// 一百次裡有幾次一定挑這塊土還沒拔過的。
    public static let missingPercent = 80
    static let fullPercent = 100
    /// 拔一隻那一種長幾年；金的再多幾年；上次拔完之後每打倒一隻關主再多幾年。
    static let yearsPerPick = 10
    static let goldYears = 20
    static let bossYears = 10
    /// 量一次體組成多幾年，幾天算一次。每個月同一天量的人，二月也要算得到，所以是 28。
    static let measureYears = 20
    static let measureDays = 28
    /// 每滿幾年慶祝一次；滿幾年在園子裡大一級。
    static let century = 100
    /// 壞掉的存檔一隻最多當成這麼多年，加起來才不會爆掉。
    static let maximumYears = 100_000
    static let tierYears = [100, 300, 500, 1000]

    public static let soils = soilNames.enumerated().map { index, soil in
        GardenSoil(
            index: index, name: soil.name, prefix: soil.prefix,
            bossName: index == 0 ? nil : TowerTables.zones[index - 1].bossName
        )
    }
    /// 照腿、推、拉、居家排，一排三種。
    public static let kinds = legKinds + pushKinds + pullKinds + homeKinds

    /// 序號夾在表裡，壞掉的存檔才不會查表查出界。
    static func clampedSoil(_ index: Int) -> Int { max(0, min(soils.count - 1, index)) }
    static func clampedSlot(_ slot: Int) -> Int { max(0, min(kindsPerGroup - 1, slot)) }
    static func clampedFace(_ face: Int) -> Int { max(0, min(faceCount - 1, face)) }

    static func soil(_ index: Int) -> GardenSoil { soils[clampedSoil(index)] }

    public static func kinds(of group: MoveGroup) -> [GardenKind] {
        switch group {
        case .legs: return legKinds
        case .push: return pushKinds
        case .pull: return pullKinds
        case .home: return homeKinds
        }
    }

    /// 偷睡的小怪叫什麼；不認得的代號是 nil。
    static func monsterName(_ code: String) -> String? { monsterNames[code] }

    private static let monsterNames = TowerTables.zones.flatMap(\.monsters)
        .reduce(into: [String: String]()) { $0[$1.code] = $1.name }

    /// 照關主的順序：掃帚、水缸、菜刀、鐵鍋、蒸籠、醬缸。
    /// 分幾行寫：多行陣列 swift-format 要尾逗號、SwiftLint 不准，單行就兩邊都過。
    private static let soilNames = lowerSoilNames + upperSoilNames
    private static let lowerSoilNames = [soilName("菜園土", ""), soilName("掃帚土", "帚")]
    private static let upperSoilNames = middleSoilNames + lastSoilNames
    private static let middleSoilNames = [soilName("水缸土", "水"), soilName("菜刀土", "刀")]
    private static let lastSoilNames = potSoilNames + [soilName("醬缸土", "醬")]
    private static let potSoilNames = [soilName("鐵鍋土", "鐵"), soilName("蒸籠土", "蒸")]

    private static let legKinds = row(.legs, ["大腿蔘", "長腿蔘", "馬步蔘"])
    private static let pushKinds = row(.push, ["胸肌蔘", "大手蔘", "圓肩蔘"])
    private static let pullKinds = row(.pull, ["倒三角蔘", "長手蔘", "麒麟臂蔘"])
    private static let homeKinds = row(.home, ["圓滾滾蔘", "倒立蔘", "棒式蔘"])

    private static func soilName(
        _ name: String, _ prefix: String
    ) -> (name: String, prefix: String) {
        (name: name, prefix: prefix)
    }

    private static func row(_ group: MoveGroup, _ names: [String]) -> [GardenKind] {
        names.enumerated().map { slot, name in GardenKind(group: group, slot: slot, name: name) }
    }
}
