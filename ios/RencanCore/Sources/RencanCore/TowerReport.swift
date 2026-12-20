import Foundation

// 妖怪廚房畫面要的東西，一次算好（2026-12-20）。畫面只排版，不自己算。
// 打怪的算法在 Tower.swift；這裡把進度與戰力組成畫面上的那幾塊：
// 眼前這一隻、卡在關主前還差多少、配招式頁每種妖怪打得快不快、換擺設。

/// 爬塔主畫面上眼前的那一隻。
public struct TowerScene: Equatable {
    public let phase: TowerPhase
    public let zone: TowerZone
    /// 第幾層，從 1 起；清完十層以後停在 10。
    public let floorNumber: Int
    /// 這一區清了幾層（0 到 10），頂端那排進度格用。
    public let clearedFloors: Int
    public let targetCode: String
    public let targetName: String
    /// 眼前這一隻怕哪一排；關主不怕任何一排，是 nil。
    public let weakness: MoveGroup?
    /// 還剩幾成血（0 到 1）。
    public let healthFraction: Double
    /// 每秒打掉多少血，畫面上跳出來的數字。
    public let damagePerSecond: Int
    /// 照現在的速度，眼前這一隻還要打幾秒。
    public let secondsLeft: Double
}

/// 這一招打怕它的妖怪有多快，配招式頁用。
public enum TowerPace: Equatable {
    /// 這一排還沒練過，或還沒入門：沒有加成。
    case slow
    /// 入門、小成。
    case steady
    /// 大成。
    case smooth
    /// 圓滿、化境。
    case fast

    private static let smoothLevel = 3

    public init(level: Int) {
        switch level {
        case ...0:
            self = .slow
        case 1..<TowerPace.smoothLevel:
            self = .steady
        case TowerPace.smoothLevel:
            self = .smooth
        default:
            self = .fast
        }
    }
}

/// 配招式頁「這一區會遇到」的一列。
public struct TowerMatchup: Equatable {
    public let monster: TowerMonster
    public let pace: TowerPace
}

/// 練哪一門功法升一階，離關主門檻就近多少。
public struct TowerMoveStep: Equatable {
    public let move: Move
    /// 升上去那一階的名字（小成、大成⋯⋯）。
    public let nextLevelName: String
    /// 升這一階加多少修為。
    public let points: Int
    /// 還差幾公斤的估計 1RM；居家功法是 nil。
    public let kgNeeded: Int?
    /// 居家功法還要多做幾下（棒式是幾秒）；槓鈴功法是 nil。
    public let countNeeded: Int?
}

/// 卡在關主前：還差多少修為，怎麼補最快。
public struct TowerGateHint: Equatable {
    /// 要到哪一期才打得開（例如「金丹中期」）。
    public let stageLabel: String
    public let pointsNeeded: Int
    /// 只靠道行要再練幾天。
    public let trainDaysAlone: Int
    /// 離下一階最近的那門功法；沒有任何一門有下一階可升是 nil。
    public let moveStep: TowerMoveStep?
    /// 那門功法升階以後，還要再練幾天；升了就夠是 0。沒有 moveStep 時跟 trainDaysAlone 一樣。
    public let trainDaysAfterStep: Int
}

/// 換擺設的結果。
public enum TowerPurchase: Equatable {
    case bought(TowerProgress)
    case alreadyOwned
    /// 靈石不夠，還差幾顆。
    case notEnough(missing: Int)
    case unknown
}

public enum TowerReporter {
    /// 主畫面上眼前那一隻。
    public static func scene(_ progress: TowerProgress, power: TowerPower) -> TowerScene {
        let clean = progress.sanitized()
        let phase = TowerEngine.phase(of: clean, points: power.points)
        let zone = TowerTables.zones[clean.zone]
        let isBoss = phase == .boss
        let monster = TowerEngine.monster(of: clean)
        let health = TowerEngine.health(isBoss: isBoss, zone: clean.zone)
        // 換對手那一刻存檔裡的 damage 還是上一隻的，結算時才歸零；畫面先當成滿血。
        let damage = clean.isFightingBoss == isBoss ? min(clean.damage, health) : 0
        let speed = TowerEngine.damagePerSecond(clean, power: power)
        let floors = TowerTables.floorsPerZone
        return TowerScene(
            phase: phase, zone: zone, floorNumber: min(clean.floor + 1, floors),
            clearedFloors: min(clean.floor, floors),
            targetCode: isBoss ? zone.bossCode : monster.code,
            targetName: isBoss ? zone.bossName : monster.name,
            weakness: isBoss ? nil : monster.weakness,
            healthFraction: (health - damage) / health,
            damagePerSecond: Int(speed.rounded()),
            secondsLeft: speed > 0 ? (health - damage) / speed : 0
        )
    }

    /// 照現在的速度，這一層還要打幾秒：眼前這一隻剩的血，加上這一層後面還沒出來的幾隻。
    /// 同一層出的是同一種小怪，所以速度不變。不在清層（打關主、歷練）時是 0。
    public static func floorSecondsLeft(_ progress: TowerProgress, power: TowerPower) -> Double {
        let clean = progress.sanitized()
        guard TowerEngine.phase(of: clean, points: power.points) == .clearing else { return 0 }
        let speed = TowerEngine.damagePerSecond(clean, power: power)
        guard speed > 0 else { return 0 }
        let health = TowerEngine.health(isBoss: false, zone: clean.zone)
        let damage = clean.isFightingBoss ? 0 : min(clean.damage, health)
        let queued = TowerTables.monstersPerFloor - clean.killsInFloor - 1
        return (health - damage + Double(queued) * health) / speed
    }

    /// 卡在關主前才有；在清層、在打關主、全部打完都是 nil。
    public static func gateHint(_ progress: TowerProgress, digest: Digest) -> TowerGateHint? {
        let clean = progress.sanitized()
        let points = digest.realm?.cultivation.total ?? 0
        guard TowerEngine.phase(of: clean, points: points) == .waiting else { return nil }
        let gate = TowerTables.gatePoints(zone: clean.zone)
        let needed = max(0, gate - points)
        let step = nearestStep(in: digest.moveCards)
        let afterStep = max(0, needed - (step?.points ?? 0))
        return TowerGateHint(
            stageLabel: Formulas.realmOf(points: gate).label, pointsNeeded: needed,
            trainDaysAlone: trainDays(for: needed), moveStep: step,
            trainDaysAfterStep: trainDays(for: afterStep)
        )
    }

    /// 這一區三種小怪，照現在帶的招各打得快不快。
    public static func matchups(zone: Int, power: TowerPower) -> [TowerMatchup] {
        TowerTables.zones[TowerTables.clampedZone(zone)].monsters.map { monster in
            TowerMatchup(
                monster: monster, pace: TowerPace(level: power.levelByGroup[monster.weakness] ?? 0)
            )
        }
    }

    /// 用靈石換一件擺設。只扣靈石、記下換到了，不碰其他進度。
    public static func buy(_ code: String, progress: TowerProgress) -> TowerPurchase {
        guard let item = TowerTables.decor.first(where: { $0.code == code }) else {
            return .unknown
        }
        guard !progress.ownedDecor.contains(code) else { return .alreadyOwned }
        guard progress.stones >= item.price else {
            return .notEnough(missing: item.price - progress.stones)
        }
        var next = progress
        next.stones -= item.price
        next.ownedDecor.append(code)
        return .bought(next)
    }

    /// 補這麼多修為，只靠道行要練幾天（無條件進位）。
    private static func trainDays(for points: Int) -> Int {
        let perDay = Tables.pointsPerTrainDay
        return (max(0, points) + perDay - 1) / perDay
    }

    /// 練過、還有下一階可升的功法裡，離下一階最近的那一門（雷達分數的小數部分最大）。
    private static func nearestStep(in cards: [MoveCard]) -> TowerMoveStep? {
        let open = cards.filter { card in
            card.hasRecords && (card.kgToNextLevel != nil || card.countToNextLevel != nil)
        }
        let nearest = open.max { left, right in
            left.score - Double(left.level) < right.score - Double(right.level)
        }
        guard let nearest, nearest.level + 1 < Tables.levelNames.count else { return nil }
        let gain = Tables.moveLevelPoints[nearest.level + 1] - Tables.moveLevelPoints[nearest.level]
        return TowerMoveStep(
            move: nearest.move, nextLevelName: Tables.levelNames[nearest.level + 1], points: gain,
            kgNeeded: nearest.kgToNextLevel, countNeeded: nearest.countToNextLevel
        )
    }
}
