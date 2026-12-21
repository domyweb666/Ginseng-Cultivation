import Foundation

// 妖怪廚房（放置打怪）的進度、戰力與離線結算，2026-12-22 改版。表與數值在 TowerTables.swift，
// 開著畫面時一拍一拍打的那一套在 TowerBattle.swift。
// 沒有亂數：同樣的進度、同樣的戰力、同樣的時間，結果一定一樣。
// 沒有輸：打不過關主牠就跑掉，不扣東西、不退層，留在同一層打小怪賺靈石。

/// 存下來的進度。只會往前走。
public struct TowerProgress: Equatable, Codable {
    /// 第幾輪，從 0 起：六區打完接下一輪，同樣六區、血量更高。
    public var round = 0
    /// 現在在第幾區，從 0 起。
    public var zone = 0
    /// 這一區的第幾層，從 0 起。
    public var floor = 0
    /// 這一層打倒幾隻了；等於 TowerTables.killsPerFloor 就是輪到關主。
    public var killsInFloor = 0
    /// 這一層的關主打輸過。打得贏之前不會自己再出來，滿十隻就重數。
    public var hasLostToBoss = false
    public var stones = 0
    public var totalKills = 0
    /// 圖鑑：打倒過的小怪與關主的代號，照打倒的先後。
    public var seenCodes: [String] = []
    /// 換到的擺設代號，照換的先後。
    public var ownedDecor: [String] = []
    /// 用靈石升到幾級：排的名字（MoveGroup 的 rawValue）對到級數。跟著排存，
    /// 換成同一排的另一門不會歸零；階數上限變低時這裡不動，只是生效的級數夾在上限。
    public var skillLevels: [String: Int] = [:]
    /// 上次結算的時間（1970 年起的秒數）；還沒開始是 nil。
    public var lastSettledAt: Double?

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case round, zone, floor, killsInFloor, hasLostToBoss, stones, totalKills, seenCodes
        case ownedDecor, skillLevels, lastSettledAt
    }

    /// 新欄位在舊存檔裡沒有，一律可以缺。沒有 round 的是 1.2（55）以前慢速爬塔的存檔：
    /// 靈石、擺設、圖鑑、第幾區照舊；那時一層打 45 分鐘，跟現在的層不是同一種東西，從那一區第一層開始。
    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        zone = try box.decodeIfPresent(Int.self, forKey: .zone) ?? 0
        stones = try box.decodeIfPresent(Int.self, forKey: .stones) ?? 0
        totalKills = try box.decodeIfPresent(Int.self, forKey: .totalKills) ?? 0
        seenCodes = try box.decodeIfPresent([String].self, forKey: .seenCodes) ?? []
        ownedDecor = try box.decodeIfPresent([String].self, forKey: .ownedDecor) ?? []
        lastSettledAt = try box.decodeIfPresent(Double.self, forKey: .lastSettledAt)
        guard let savedRound = try box.decodeIfPresent(Int.self, forKey: .round) else { return }
        round = savedRound
        floor = try box.decodeIfPresent(Int.self, forKey: .floor) ?? 0
        killsInFloor = try box.decodeIfPresent(Int.self, forKey: .killsInFloor) ?? 0
        hasLostToBoss = try box.decodeIfPresent(Bool.self, forKey: .hasLostToBoss) ?? false
        skillLevels = try box.decodeIfPresent([String: Int].self, forKey: .skillLevels) ?? [:]
    }

    /// 從頭數下來是第幾層，血量照這個算。
    public var floorIndex: Int {
        (round * TowerTables.zoneCount + zone) * TowerTables.floorsPerZone + floor
    }

    /// 這一排用靈石升到幾級；沒升過是 1（練了一次就學會第 1 級）。
    public func boughtLevel(_ group: MoveGroup) -> Int {
        max(1, min(TowerTables.highestLevel, skillLevels[group.rawValue] ?? 1))
    }

    /// 壞掉的存檔最多當成第幾輪，數字才不會大到算不出來。
    private static let maximumRound = 20

    /// 存檔是外面進來的東西，用之前先夾回合理範圍，壞掉的數字才不會讓結算查表出界或跑不完。
    func sanitized() -> TowerProgress {
        var clean = self
        clean.round = max(0, min(TowerProgress.maximumRound, round))
        clean.zone = TowerTables.clampedZone(zone)
        clean.floor = max(0, min(TowerTables.floorsPerZone - 1, floor))
        clean.killsInFloor = max(0, min(TowerTables.killsPerFloor, killsInFloor))
        clean.stones = max(0, stones)
        clean.totalKills = max(0, totalKills)
        if let last = lastSettledAt, !last.isFinite {
            clean.lastSettledAt = nil
        }
        return clean
    }
}

/// 打怪用到的數字，全部來自真的練出來的紀錄。
public struct TowerPower: Equatable {
    /// 修為，也就是戰力。
    public let points: Int
    public let trainDays: Int
    /// 練過的排，帶上陣那一門練到第幾階（0 到 5）；沒練過的排不在裡面。
    public let stageByGroup: [MoveGroup: Int]

    public init(points: Int, trainDays: Int, stageByGroup: [MoveGroup: Int]) {
        self.points = max(0, points)
        self.trainDays = max(0, trainDays)
        self.stageByGroup = stageByGroup
    }

    public init(digest: Digest) {
        var stages: [MoveGroup: Int] = [:]
        for group in MoveGroup.allCases {
            stages[group] = TowerPower.card(for: group, in: digest.moveCards)?.level
        }
        self.init(
            points: digest.realm?.cultivation.total ?? 0, trainDays: digest.trainDays,
            stageByGroup: stages
        )
    }

    /// 戰力 = 修為，最少算一個修煉日的道行。
    public var attack: Int { max(points, TowerTables.minimumAttack) }

    /// 這一排自動帶上陣的那門功法：練過的裡面等級最高的，一樣高看離下一階近的。
    /// 這一排一門都沒練過是 nil。
    public static func card(for group: MoveGroup, in cards: [MoveCard]) -> MoveCard? {
        let own = cards.filter { $0.move.group == group && $0.hasRecords }
        return own.max { left, right in (left.level, left.score) < (right.level, right.score) }
    }

    /// 這一排的招式最高升到幾級；沒練過是 nil。
    public func levelCap(_ group: MoveGroup) -> Int? {
        stageByGroup[group].map { TowerTables.levelCap(stage: $0) }
    }
}

/// 上場那一刻的傷害：戰力加上四招生效的級數。
public struct TowerForce: Equatable {
    public let attack: Int
    /// 生效的級數，已經夾在階數上限裡；沒練過的排是 0。
    public let levels: [MoveGroup: Int]
    private static let fullPercent: Double = 100

    public init(attack: Int, levels: [MoveGroup: Int]) {
        self.attack = max(TowerTables.minimumAttack, attack)
        self.levels = levels
    }

    public init(power: TowerPower, progress: TowerProgress) {
        var levels: [MoveGroup: Int] = [:]
        for group in MoveGroup.allCases {
            guard let cap = power.levelCap(group) else { continue }
            levels[group] = min(cap, progress.boughtLevel(group))
        }
        self.init(attack: power.attack, levels: levels)
    }

    /// 普通攻擊砍一下：戰力 × 揮一次的秒數。
    public func strike(_ swing: TowerSwing) -> Double {
        Double(attack * swing.beats) * TowerTables.beatSeconds
    }

    /// 點妖怪多打的那一下。
    public var tap: Double { Double(attack) * TowerTables.tapShare }

    /// 四招加起來是戰力的幾倍；怕的那一招算兩倍。
    public func multiplier(against weakness: MoveGroup?) -> Double {
        let total = levels.values.reduce(0, +)
        let extra = weakness.map { Double(levels[$0] ?? 0) } ?? 0
        let bonus = Double(total) + extra * (TowerTables.weaknessMultiplier - 1)
        return 1 + bonus / TowerForce.fullPercent
    }

    /// 每秒打掉多少血。關主沒有弱點，給 nil。
    public func damagePerSecond(against weakness: MoveGroup?) -> Double {
        Double(attack) * multiplier(against: weakness)
    }

    /// 這一招放一次打多少：戰力 × 級數% × 冷卻秒數；妖怪怕這一排就兩倍。
    public func skillDamage(_ group: MoveGroup, against weakness: MoveGroup?) -> Double {
        let level = Double(levels[group] ?? 0)
        let beats = Double(TowerTables.cooldownBeats[group] ?? 0)
        let share = level / TowerForce.fullPercent * beats * TowerTables.beatSeconds
        return Double(attack) * share * (group == weakness ? TowerTables.weaknessMultiplier : 1)
    }

    /// 打不打得贏這一層的關主。關主戰的限時是每一招冷卻的整數倍，照每秒傷害算就剛好準。
    public func canBeatBoss(floorIndex: Int) -> Bool {
        let needed = TowerTables.requiredDamage(floorIndex: floorIndex)
        return damagePerSecond(against: nil) >= needed * (1 - TowerForce.tolerance)
    }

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
    /// 這一層打倒幾隻之後，眼前那一隻是誰：三種小怪輪著出。
    public static func monster(of progress: TowerProgress) -> TowerMonster {
        let zone = TowerTables.zones[TowerTables.clampedZone(progress.zone)]
        let turn = max(0, progress.floor) + max(0, progress.killsInFloor)
        return zone.monsters[turn % zone.monsters.count]
    }

    /// 滿十隻之後關主出不出來：還沒輸過就出來；輸過的，要現在打得贏才自己再出來。
    public static func meetsBoss(_ progress: TowerProgress, force: TowerForce) -> Bool {
        !progress.hasLostToBoss || force.canBeatBoss(floorIndex: progress.floorIndex)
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
        let force = TowerForce(power: power, progress: progress)
        var remaining = run.foughtSeconds
        while remaining > 0 {
            remaining = climb(&progress, run: &run, force: force, seconds: remaining)
        }
        progress.lastSettledAt = now
        return TowerSettlement(progress: progress, run: run)
    }

    /// 打這一層，回傳剩下幾秒。一層只看十隻，過得了就往上一層；
    /// 過不了就把剩下的時間一次除完，不一隻一隻跑。
    private static func climb(
        _ progress: inout TowerProgress, run: inout TowerRun, force: TowerForce, seconds: Double
    ) -> Double {
        guard progress.killsInFloor < TowerTables.killsPerFloor else {
            return fightBoss(&progress, run: &run, force: force, seconds: seconds)
        }
        if progress.killsInFloor == 0, !meetsBoss(progress, force: force) {
            return grind(&progress, run: &run, force: force, seconds: seconds)
        }
        let needed = killSeconds(monster(of: progress), progress: progress, force: force)
        guard needed <= seconds else { return 0 }
        defeatMonster(&progress, run: &run)
        startOverIfBossStaysAway(&progress, force: force)
        return seconds - needed
    }

    /// 關主打不贏：十隻一組整批算，剩下不滿一組的再一隻一隻算（最多九隻）。
    private static func grind(
        _ progress: inout TowerProgress, run: inout TowerRun, force: TowerForce, seconds: Double
    ) -> Double {
        var probe = progress
        var lapSeconds: Double = 0
        for index in 0..<TowerTables.killsPerFloor {
            probe.killsInFloor = index
            lapSeconds += killSeconds(monster(of: probe), progress: probe, force: force)
        }
        let laps = Int(seconds / lapSeconds)
        if laps > 0 {
            for index in 0..<TowerTables.killsPerFloor {
                progress.killsInFloor = index
                defeatMonster(&progress, run: &run, count: laps)
            }
            progress.killsInFloor = 0
        }
        var remaining = seconds - Double(laps) * lapSeconds
        while remaining > 0, progress.killsInFloor < TowerTables.killsPerFloor - 1 {
            let needed = killSeconds(monster(of: progress), progress: progress, force: force)
            guard needed <= remaining else { break }
            defeatMonster(&progress, run: &run)
            remaining -= needed
        }
        return 0
    }

    /// 離線遇到關主：時間不夠打完就留到下次打開再打；打不贏花掉 30 秒，記下輸過。
    private static func fightBoss(
        _ progress: inout TowerProgress, run: inout TowerRun, force: TowerForce, seconds: Double
    ) -> Double {
        let index = progress.floorIndex
        let canWin = force.canBeatBoss(floorIndex: index)
        let damage = force.damagePerSecond(against: nil)
        let needed = fightSeconds(TowerTables.bossHealth(floorIndex: index), damage: damage)
        let limit = Double(TowerTables.bossBeats) * TowerTables.beatSeconds
        let pause = Double(TowerTables.entranceBeats + TowerTables.respawnBeats)
        let total = min(limit, needed) + pause * TowerTables.beatSeconds
        guard total <= seconds else { return 0 }
        if canWin {
            defeatBoss(&progress, run: &run)
        } else {
            loseToBoss(&progress)
        }
        return seconds - total
    }

    /// 打倒一隻要幾秒，加上換下一隻的空檔。
    static func killSeconds(
        _ monster: TowerMonster, progress: TowerProgress, force: TowerForce
    ) -> Double {
        let damage = force.damagePerSecond(against: monster.weakness)
        let health = TowerTables.monsterHealth(floorIndex: progress.floorIndex)
        let pause = Double(TowerTables.respawnBeats) * TowerTables.beatSeconds
        return fightSeconds(health, damage: damage) + pause
    }

    /// 這麼多血要打幾秒，往上取整到半秒，至少半秒。
    private static func fightSeconds(_ health: Double, damage: Double) -> Double {
        let steps = health / damage / TowerTables.settleStepSeconds * (1 - TowerForce.tolerance)
        return max(1, steps.rounded(.up)) * TowerTables.settleStepSeconds
    }

    /// 打倒眼前這一種小怪 count 隻：拿靈石、進圖鑑。這一層的隻數只加一。
    static func defeatMonster(
        _ progress: inout TowerProgress, run: inout TowerRun, count: Int = 1
    ) {
        let reward = TowerTables.stones(zone: progress.zone, round: progress.round) * count
        record(monster(of: progress).code, in: &progress, run: &run)
        progress.totalKills += count
        progress.stones += reward
        progress.killsInFloor += 1
        run.kills += count
        run.stones += reward
    }

    /// 滿十隻了，可是關主現在打不贏、又已經輸過：重新數。
    static func startOverIfBossStaysAway(_ progress: inout TowerProgress, force: TowerForce) {
        guard progress.killsInFloor >= TowerTables.killsPerFloor else { return }
        if !meetsBoss(progress, force: force) {
            progress.killsInFloor = 0
        }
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
        progress.hasLostToBoss = false
        progress.floor += 1
        guard progress.floor >= TowerTables.floorsPerZone else { return }
        progress.floor = 0
        progress.zone = zone + 1
        guard progress.zone >= TowerTables.zoneCount else { return }
        progress.zone = 0
        progress.round += 1
    }

    /// 時間到、關主跑掉：不扣東西，留在同一層從頭數。
    static func loseToBoss(_ progress: inout TowerProgress) {
        progress.hasLostToBoss = true
        progress.killsInFloor = 0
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
