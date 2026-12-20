import Foundation

// 妖怪廚房（放置爬塔）的進度與結算，2026-12-20。表與數值在 TowerTables.swift。
// 整座塔只有一個動作：結算（settle）。把「上次結算到現在」經過的時間（最多算到閉關上限）
// 照現在的攻擊一路打下去，打到時間用完。app 開著時每秒結算一次，關掉再開就是一次算完一整段，
// 兩種走的是同一條路，所以不開 app 也在打。
// 沒有亂數：同樣的進度、同樣的戰力、同樣的時間，結果一定一樣。
// 沒有輸：人蔘精不會死、進度不會倒退，修為不夠只是停在關主前面歷練。

/// 爬塔現在在做什麼。
public enum TowerPhase: Equatable {
    /// 在清這一區的十層小怪。
    case clearing
    /// 修為到了，正在打關主。
    case boss
    /// 十層清完、修為還不到關主門檻：停在關主前面歷練（重打這一區賺靈石）。
    case waiting
    /// 六區的關主都打完了，留在最後一區歷練。
    case finished
}

/// 存下來的爬塔進度。只會往前走。
public struct TowerProgress: Equatable, Codable {
    /// 現在在第幾區，從 0 起。
    public var zone = 0
    /// 這一區清了幾層；等於 TowerTables.floorsPerZone 就是清完了，停在關主前。
    public var floor = 0
    /// 這一層打倒幾隻了。
    public var killsInFloor = 0
    /// 眼前這一隻已經打掉多少血。
    public var damage: Double = 0
    /// 眼前這一隻是不是關主（換對手時把 damage 歸零用）。
    public var isFightingBoss = false
    /// 這一區歷練打倒幾隻了，三種小怪照這個輪。
    public var roamKills = 0
    /// 打過幾個關主；等於區數就是全部打完。
    public var defeatedBosses = 0
    public var stones = 0
    public var totalKills = 0
    /// 圖鑑：打倒過的小怪與關主的代號，照打倒的先後。
    public var seenCodes: [String] = []
    /// 換到的擺設代號，照換的先後。
    public var ownedDecor: [String] = []
    /// 上次結算的時間（1970 年起的秒數）；還沒開始是 nil。
    public var lastSettledAt: Double?

    public init() {}

    public var isFinished: Bool { defeatedBosses >= TowerTables.zoneCount }

    /// 存檔是外面進來的東西，用之前先夾回合理範圍，壞掉的數字才不會讓結算查表出界或跑不完。
    func sanitized() -> TowerProgress {
        var clean = self
        clean.zone = TowerTables.clampedZone(zone)
        clean.floor = max(0, min(TowerTables.floorsPerZone, floor))
        clean.killsInFloor = max(0, min(TowerTables.monstersPerFloor - 1, killsInFloor))
        clean.damage = damage.isFinite ? max(0, damage) : 0
        clean.roamKills = max(0, roamKills)
        clean.defeatedBosses = max(0, min(TowerTables.zoneCount, defeatedBosses))
        clean.stones = max(0, stones)
        clean.totalKills = max(0, totalKills)
        if let last = lastSettledAt, !last.isFinite {
            clean.lastSettledAt = nil
        }
        return clean
    }
}

/// 帶哪四招上陣：四排各一招。沒選的那一排自動帶等級最高的。
public struct TowerLoadout: Equatable, Codable {
    /// 排的名字（MoveGroup 的 rawValue）對到功法代號（MoveKey 的 rawValue）。
    public var chosen: [String: String] = [:]

    public init() {}

    /// 這一排帶上陣的那門功法。選過、而且那門真的屬於這一排、練過，就用選的；
    /// 不然自動帶這一排等級最高的（一樣高看離下一階近的）。這一排一門都沒練過是 nil。
    public func card(for group: MoveGroup, in cards: [MoveCard]) -> MoveCard? {
        let own = cards.filter { $0.move.group == group && $0.hasRecords }
        let code = chosen[group.rawValue]
        if let picked = own.first(where: { $0.move.key.rawValue == code }) {
            return picked
        }
        return own.max { left, right in (left.level, left.score) < (right.level, right.score) }
    }

    public mutating func choose(_ move: Move) {
        chosen[move.group.rawValue] = move.key.rawValue
    }
}

/// 打怪用到的數字，全部來自真的練出來的紀錄。
public struct TowerPower: Equatable {
    /// 修為。關主門檻比的是這個。
    public let points: Int
    public let sectRank: Int
    public let trainDays: Int
    /// 每一排帶上陣那一招的等級（0 到 5）；沒練過的排是 0。
    public let levelByGroup: [MoveGroup: Int]

    public init(points: Int, sectRank: Int, trainDays: Int, levelByGroup: [MoveGroup: Int]) {
        self.points = max(0, points)
        self.sectRank = max(0, min(Tables.ranks.count - 1, sectRank))
        self.trainDays = max(0, trainDays)
        self.levelByGroup = levelByGroup
    }

    public init(digest: Digest, loadout: TowerLoadout) {
        var levels: [MoveGroup: Int] = [:]
        for group in MoveGroup.allCases {
            levels[group] = loadout.card(for: group, in: digest.moveCards)?.level ?? 0
        }
        self.init(
            points: digest.realm?.cultivation.total ?? 0, sectRank: digest.sect.rankIndex,
            trainDays: digest.trainDays, levelByGroup: levels
        )
    }

    /// 攻擊 = 修為，最少算一個修煉日的道行。
    public var attack: Int { max(points, TowerTables.minimumAttack) }

    /// 同門助戰：宗門每一階快一點。
    public var sectMultiplier: Double { 1 + TowerTables.sectBonusPerRank * Double(sectRank) }

    /// 打怕這一排的妖怪時快幾成。
    public func counterMultiplier(against group: MoveGroup) -> Double {
        let level = max(0, min(Tables.levelNames.count - 1, levelByGroup[group] ?? 0))
        return 1 + TowerTables.counterBonusPerLevel * Double(level)
    }
}

/// 一段時間裡打出來的成果；「閉關歸來」寫的就是這個。可以把好幾段加起來。
public struct TowerRun: Equatable, Codable {
    /// 離開多久（秒），還沒套上限。
    public var awaySeconds: Double = 0
    /// 真的算進去打的秒數（最多到閉關上限）。
    public var foughtSeconds: Double = 0
    public var kills = 0
    public var stones = 0
    public var floorsCleared = 0
    /// 這一段新進圖鑑的代號。
    public var newCodes: [String] = []
    /// 這一段打過的關主是第幾區的（從 0 起）。
    public var defeatedBossZones: [Int] = []

    public init() {}

    public var isEmpty: Bool { kills == 0 && defeatedBossZones.isEmpty }

    public func merged(with later: TowerRun) -> TowerRun {
        var sum = self
        sum.awaySeconds += later.awaySeconds
        sum.foughtSeconds += later.foughtSeconds
        sum.kills += later.kills
        sum.stones += later.stones
        sum.floorsCleared += later.floorsCleared
        sum.newCodes += later.newCodes.filter { !newCodes.contains($0) }
        sum.defeatedBossZones += later.defeatedBossZones
        return sum
    }
}

public struct TowerSettlement: Equatable {
    public let progress: TowerProgress
    public let run: TowerRun
}

public enum TowerEngine {
    /// 一次結算最多走幾步。閉關最長 24 小時、歷練最快約 5 分鐘一隻，正常不到一千步；
    /// 這個上限只是保險，存檔壞掉也一定跑得完。
    private static let maximumSteps = 20_000

    /// 現在在做什麼。points 是現在的修為。
    public static func phase(of progress: TowerProgress, points: Int) -> TowerPhase {
        if progress.floor < TowerTables.floorsPerZone { return .clearing }
        if progress.defeatedBosses > progress.zone { return .finished }
        return points >= TowerTables.gatePoints(zone: progress.zone) ? .boss : .waiting
    }

    /// 眼前這一隻小怪：清層時照樓層輪三種，歷練時照打倒的隻數輪。
    public static func monster(of progress: TowerProgress) -> TowerMonster {
        let zone = TowerTables.zones[TowerTables.clampedZone(progress.zone)]
        let isClearing = progress.floor < TowerTables.floorsPerZone
        let turn = isClearing ? progress.floor : progress.roamKills
        return zone.monsters[max(0, turn) % zone.monsters.count]
    }

    /// 現在每秒打掉多少血。歷練的妖怪跟著你變強：攻擊照這一區的入場門檻算，
    /// 只有帶對招與同門助戰會變快，修為再高靈石也不會多到沒意義（tower_sim.py 的第三點）。
    /// 關主只看攻擊，跟帶什麼招無關。
    public static func damagePerSecond(_ progress: TowerProgress, power: TowerPower) -> Double {
        let sect = power.sectMultiplier
        switch phase(of: progress, points: power.points) {
        case .boss:
            return Double(power.attack) * sect
        case .clearing:
            let counter = power.counterMultiplier(against: monster(of: progress).weakness)
            return Double(power.attack) * sect * counter
        case .waiting, .finished:
            let counter = power.counterMultiplier(against: monster(of: progress).weakness)
            let attack = min(power.attack, TowerTables.entryAttack(zone: progress.zone))
            return Double(attack) * sect * counter
        }
    }

    /// 把上次結算到 now 這段時間打完。第一次呼叫只記下開始的時間；時鐘往回調也只重記時間，不補打。
    public static func settle(
        _ start: TowerProgress, power: TowerPower, now: Double
    ) -> TowerSettlement {
        var progress = start.sanitized()
        var run = TowerRun()
        guard now.isFinite else { return TowerSettlement(progress: progress, run: run) }
        guard let last = progress.lastSettledAt, now > last else {
            progress.lastSettledAt = now
            return TowerSettlement(progress: progress, run: run)
        }
        let capHours = TowerTables.seclusionHours(trainDays: power.trainDays)
        let away = now - last
        var remaining = min(away, Double(capHours) * TowerTables.secondsPerHour)
        run.awaySeconds = away
        run.foughtSeconds = remaining
        var steps = 0
        while remaining > 0, steps < maximumSteps {
            steps += 1
            remaining = advance(&progress, run: &run, power: power, seconds: remaining)
        }
        progress.lastSettledAt = now
        return TowerSettlement(progress: progress, run: run)
    }

    /// 打眼前這一隻，最多打 seconds 秒；回傳剩下的秒數（打不死就是 0）。
    private static func advance(
        _ progress: inout TowerProgress, run: inout TowerRun, power: TowerPower, seconds: Double
    ) -> Double {
        let isBoss = phase(of: progress, points: power.points) == .boss
        if isBoss != progress.isFightingBoss {
            progress.isFightingBoss = isBoss
            progress.damage = 0
        }
        let health = health(isBoss: isBoss, zone: progress.zone)
        let speed = damagePerSecond(progress, power: power)
        guard speed > 0 else { return 0 }
        let needed = max(0, health - progress.damage) / speed
        guard needed <= seconds else {
            progress.damage += seconds * speed
            return 0
        }
        progress.damage = 0
        if isBoss {
            defeatBoss(&progress, run: &run)
        } else {
            defeatMonster(&progress, run: &run)
        }
        return seconds - needed
    }

    /// 眼前這一隻的血量。
    public static func health(isBoss: Bool, zone: Int) -> Double {
        isBoss ? TowerTables.bossHealth(zone: zone) : TowerTables.monsterHealth(zone: zone)
    }

    private static func defeatMonster(_ progress: inout TowerProgress, run: inout TowerRun) {
        let code = monster(of: progress).code
        let reward = TowerTables.stonesPerKill[TowerTables.clampedZone(progress.zone)]
        record(code, in: &progress, run: &run)
        progress.totalKills += 1
        progress.stones += reward
        run.kills += 1
        run.stones += reward
        guard progress.floor < TowerTables.floorsPerZone else {
            progress.roamKills += 1
            return
        }
        progress.killsInFloor += 1
        guard progress.killsInFloor >= TowerTables.monstersPerFloor else { return }
        progress.killsInFloor = 0
        progress.floor += 1
        run.floorsCleared += 1
    }

    /// 打過關主：拿靈石、進圖鑑，還有下一區就進下一區；最後一區打完就留在那裡歷練。
    private static func defeatBoss(_ progress: inout TowerProgress, run: inout TowerRun) {
        let zone = TowerTables.clampedZone(progress.zone)
        let reward = TowerTables.stonesPerKill[zone] * TowerTables.bossStoneKills
        record(TowerTables.zones[zone].bossCode, in: &progress, run: &run)
        progress.stones += reward
        run.stones += reward
        run.defeatedBossZones.append(zone)
        progress.defeatedBosses = zone + 1
        progress.isFightingBoss = false
        guard zone + 1 < TowerTables.zoneCount else { return }
        progress.zone = zone + 1
        progress.floor = 0
        progress.killsInFloor = 0
        progress.roamKills = 0
    }

    private static func record(
        _ code: String, in progress: inout TowerProgress, run: inout TowerRun
    ) {
        guard !progress.seenCodes.contains(code) else { return }
        progress.seenCodes.append(code)
        run.newCodes.append(code)
    }
}
