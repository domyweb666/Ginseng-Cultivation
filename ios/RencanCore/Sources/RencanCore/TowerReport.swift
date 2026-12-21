import Foundation

// 妖怪廚房畫面要的東西，一次算好（2026-12-22 改版）。畫面只排版，不自己算。
// 打怪的算法在 Tower.swift 與 TowerBattle.swift；這裡是升招式清單、打不過關主時還差多少、換擺設。

/// 升招式清單的一列，也是畫面底下那四顆圓鈕的一顆。
public struct TowerSkill: Equatable {
    public enum Upgrade: Equatable {
        /// 靈石夠，花 cost 顆升一級。
        case ready(cost: Int)
        /// 還差 missing 顆。
        case short(cost: Int, missing: Int)
        /// 升到這一階的上限了，要真的練到 nextStage 才能再升。
        case needsStage(nextStage: String)
        /// 化境也升滿了。
        case full
        /// 這一排一門都沒練過。
        case untrained
    }

    public let group: MoveGroup
    /// 練得最好的那一門，級數上限看它；沒練過是 nil。
    public let move: Move?
    /// 這一排練過、會輪流放的功法，照 Tables.moves 的順序。
    public let moves: [Move]
    /// 那一門練到哪一階的名字；沒練過是 nil。
    public let stageName: String?
    /// 生效的級數；沒練過是 0。
    public let level: Int
    public let levelCap: Int
    public let upgrade: Upgrade
}

/// 升招式的結果。
public enum TowerUpgradeResult: Equatable {
    case upgraded(TowerProgress)
    /// 靈石不夠、到頂了或還沒練。
    case refused
}

/// 練哪一門功法升一階，戰力就多多少。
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

/// 關主跑掉之後那張卡：還差多少，怎麼補最快。
public struct TowerBossHint: Equatable {
    /// 四招不變的話，戰力還要多多少才打得贏；至少 1。
    public let attackNeeded: Int
    /// 現在有沒有哪一招可以用靈石升。
    public let canUpgrade: Bool
    /// 離下一階最近的那門功法；沒有任何一門有下一階可升是 nil。
    public let moveStep: TowerMoveStep?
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
    /// 四排的招式，照腿、推、拉、居家排。
    public static func skills(_ progress: TowerProgress, digest: Digest) -> [TowerSkill] {
        let force = TowerForce(power: TowerPower(digest: digest), progress: progress)
        return MoveGroup.allCases.map { group in
            let card = TowerPower.card(for: group, in: digest.moveCards)
            let cap = card.map { TowerTables.levelCap(stage: $0.level) } ?? 0
            return TowerSkill(
                group: group, move: card?.move,
                moves: TowerMoves.trained(group, in: digest.moveCards), stageName: card?.levelName,
                level: force.levels[group] ?? 0, levelCap: cap,
                upgrade: upgrade(card, level: force.levels[group] ?? 0, stones: progress.stones)
            )
        }
    }

    private static func upgrade(
        _ card: MoveCard?, level: Int, stones: Int
    ) -> TowerSkill.Upgrade {
        guard let card else { return .untrained }
        guard level < TowerTables.levelCap(stage: card.level) else {
            guard let nextStage = card.nextLevelName else { return .full }
            return .needsStage(nextStage: nextStage)
        }
        let cost = TowerTables.upgradeCost(level: level)
        return stones >= cost ? .ready(cost: cost) : .short(cost: cost, missing: cost - stones)
    }

    /// 花靈石把這一排的招式升一級。只扣靈石、記下級數，不碰其他進度。
    public static func upgrade(
        _ group: MoveGroup, progress: TowerProgress, digest: Digest
    ) -> TowerUpgradeResult {
        let skill = skills(progress, digest: digest).first { $0.group == group }
        guard let skill, case .ready(let cost) = skill.upgrade else { return .refused }
        var next = progress
        next.stones -= cost
        next.skillLevels[group.rawValue] = skill.level + 1
        return .upgraded(next)
    }

    /// 這一層的關主打不贏時，戰力還差多少、哪一門最接近升階。progress 要停在輸掉的那一層。
    public static func bossHint(_ progress: TowerProgress, digest: Digest) -> TowerBossHint {
        let clean = progress.sanitized()
        let force = TowerForce(power: TowerPower(digest: digest), progress: clean)
        let needed = TowerTables.requiredDamage(floorIndex: clean.floorIndex)
        let attack = (needed / force.multiplier(against: nil)).rounded(.up)
        let canUpgrade = skills(clean, digest: digest).contains { skill in
            if case .ready = skill.upgrade { return true }
            return false
        }
        return TowerBossHint(
            attackNeeded: max(1, Int(attack) - force.attack), canUpgrade: canUpgrade,
            moveStep: nearestStep(in: digest.moveCards)
        )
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
