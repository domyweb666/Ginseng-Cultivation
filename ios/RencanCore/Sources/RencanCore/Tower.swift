import Foundation

// 妖怪廚房的戰力與離線結算，2026-12-22 改版。存檔在 TowerProgress.swift，大招怎麼來在
// TowerCharges.swift，表與數值在 TowerTables.swift，開著畫面時一拍一拍打的那一套在 TowerBattle.swift。
// 沒有亂數：同樣的進度、同樣的戰力、同樣的時間，結果一定一樣。
// 小怪自動打，賺靈石；關主只吃大招，所以離線只會一直打同一層的小怪，不會往上走。

/// 打怪用到的數字，全部來自真的練出來的紀錄。
public struct TowerPower: Equatable {
    /// 修為，也就是戰力。
    public let points: Int
    public let trainDays: Int

    public init(points: Int, trainDays: Int) {
        self.points = max(0, points)
        self.trainDays = max(0, trainDays)
    }

    public init(digest: Digest) {
        self.init(points: digest.realm?.cultivation.total ?? 0, trainDays: digest.trainDays)
    }

    /// 戰力 = 修為，最少算一個修煉日的道行。
    public var attack: Int { max(points, TowerTables.minimumAttack) }
}

/// 上場那一刻的傷害，只打得動小怪。
public struct TowerForce: Equatable {
    public let attack: Int

    public init(attack: Int) {
        self.attack = max(TowerTables.minimumAttack, attack)
    }

    public init(power: TowerPower) {
        self.init(attack: power.attack)
    }

    /// 普通攻擊砍一下：戰力 × 揮一次的秒數。
    public func strike(_ swing: TowerSwing) -> Double {
        Double(attack * swing.beats) * TowerTables.beatSeconds
    }

    /// 點妖怪多打的那一下。
    public var tap: Double { Double(attack) * TowerTables.tapShare }

    /// 每秒打掉多少血。
    public var damagePerSecond: Double { Double(attack) }

    /// 浮點數加很多次的誤差放這麼寬。
    static let tolerance = 1e-9
}

/// 一段時間裡打出來的成果；「你回來了」寫的就是這個。可以把好幾段加起來。
public struct TowerRun: Equatable, Codable {
    /// 離開多久（秒），還沒套上限。
    public var awaySeconds: Double = 0
    /// 真的算進去打的秒數（最多到離線上限）。
    public var foughtSeconds: Double = 0
    public var kills = 0
    public var stones = 0
    /// 往上打了幾層。
    public var floorsCleared = 0
    /// 這一段新進圖鑑的代號。
    public var newCodes: [String] = []

    public init() {}

    public var isEmpty: Bool { kills == 0 && floorsCleared == 0 }

    public func merged(with later: TowerRun) -> TowerRun {
        var sum = self
        sum.awaySeconds += later.awaySeconds
        sum.foughtSeconds += later.foughtSeconds
        sum.kills += later.kills
        sum.stones += later.stones
        sum.floorsCleared += later.floorsCleared
        sum.newCodes += later.newCodes.filter { !newCodes.contains($0) }
        return sum
    }
}

public struct TowerSettlement: Equatable {
    public let progress: TowerProgress
    public let run: TowerRun
}

public enum TowerEngine {
    /// 眼前那一隻小怪是誰：三種輪著出。關主躲著的時候層裡的隻數不動，所以照總隻數輪。
    public static func monster(of progress: TowerProgress) -> TowerMonster {
        let zone = TowerTables.zones[TowerTables.clampedZone(progress.zone)]
        return zone.monsters[max(0, progress.totalKills) % zone.monsters.count]
    }

    /// 把上次結算到 now 這段時間整批算完。第一次呼叫只記下開始的時間；
    /// 時鐘往回調也只重記時間，不補打。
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
        run.awaySeconds = now - last
        run.foughtSeconds = min(now - last, Double(capHours) * TowerTables.secondsPerHour)
        let each = killSeconds(progress, force: TowerForce(power: power), swing: .standard)
        // 剛好整除的時候，浮點數誤差不能少算一隻
        let kills = Int(run.foughtSeconds / each * (1 + TowerForce.tolerance))
        defeatMonsters(&progress, run: &run, count: kills)
        progress.lastSettledAt = now
        return TowerSettlement(progress: progress, run: run)
    }

    /// 打倒一隻要幾秒，跟開著看的節奏一樣：砍幾劍，加上收劍裝不下的換場空檔。
    static func killSeconds(
        _ progress: TowerProgress, force: TowerForce, swing: TowerSwing
    ) -> Double {
        let health = TowerTables.monsterHealth(
            floorIndex: progress.floorIndex, attack: force.attack
        )
        let hits = health / force.strike(swing) * (1 - TowerForce.tolerance)
        let followThrough = swing.beats - swing.hitBeat - 1
        let wait = max(0, TowerTables.respawnBeats - followThrough)
        let beats = max(1, Int(hits.rounded(.up))) * swing.beats + wait
        return Double(beats) * TowerTables.beatSeconds
    }

    /// 連著打倒 count 隻小怪：拿靈石、進圖鑑。這一層的隻數數滿就停，關主在等。
    static func defeatMonsters(
        _ progress: inout TowerProgress, run: inout TowerRun, count: Int
    ) {
        guard count > 0 else { return }
        let reward = TowerTables.stones(zone: progress.zone, round: progress.round) * count
        let kinds = TowerTables.zones[TowerTables.clampedZone(progress.zone)].monsters.count
        for _ in 0..<min(count, kinds) {
            record(monster(of: progress).code, in: &progress, run: &run)
            progress.totalKills += 1
        }
        progress.totalKills += count - min(count, kinds)
        progress.stones += reward
        progress.killsInFloor = min(TowerTables.killsPerFloor, progress.killsInFloor + count)
        run.kills += count
        run.stones += reward
    }

    /// 打贏關主：拿靈石、進圖鑑，往上一層；十層換下一區，六區換下一輪。
    static func defeatBoss(_ progress: inout TowerProgress, run: inout TowerRun) {
        let zone = TowerTables.clampedZone(progress.zone)
        let reward = bossReward(progress)
        record(TowerTables.zones[zone].bossCode, in: &progress, run: &run)
        progress.stones += reward
        run.stones += reward
        run.floorsCleared += 1
        progress.killsInFloor = 0
        progress.bossCells = TowerTables.bossCells
        progress.bossHits = [:]
        progress.floor += 1
        guard progress.floor >= TowerTables.floorsPerZone else { return }
        progress.floor = 0
        progress.zone = zone + 1
        guard progress.zone >= TowerTables.zoneCount else { return }
        progress.zone = 0
        progress.round += 1
    }

    /// 這一層的關主給幾顆靈石。
    public static func bossReward(_ progress: TowerProgress) -> Int {
        let each = TowerTables.stones(zone: progress.zone, round: progress.round)
        return each * TowerTables.bossStoneKills
    }

    private static func record(
        _ code: String, in progress: inout TowerProgress, run: inout TowerRun
    ) {
        guard !progress.seenCodes.contains(code) else { return }
        progress.seenCodes.append(code)
        run.newCodes.append(code)
    }
}
