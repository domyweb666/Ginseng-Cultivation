import Foundation
import Observation
import RencanCore

/// 特效的數字，照介面稿。
private enum Metrics {
    static let numberSeconds: Double = 0.72
    static let cellsSeconds: Double = 1
    static let calloutSeconds: Double = 0.82
    static let stoneSeconds: Double = 1.2
    static let strikeWeight: Double = 0.7
    static let skillWeight: Double = 1.6
    /// 剛掉的那幾格血先閃白多久
    static let flashSeconds: Double = 0.16
    /// 畫面震多大：一發大招、打中弱點、關主落地
    static let throwShake: Double = 6
    static let weakShake: Double = 11
    static let landShake: Double = 9
}

/// 戰場上正在播的東西：特效、妖怪的反應、揮劍、震動、逐格圖（2026-12-22 從 TowerStage 分出來）。
/// 什麼時候發生什麼事由 TowerStage 決定，這裡只管那件事看起來怎樣。
@MainActor
@Observable
final class TowerShow {
    private(set) var effects: [TowerEffect] = []
    private(set) var moments = TowerMoments()
    private(set) var swungAt: Double?
    /// 剛掉、正在閃白的格數。
    private(set) var flashedCells = 0
    /// 多一次就震一下（TowerScreen 看這個數字），這一次震多大。
    private(set) var shakeCount = 0
    private(set) var shakeStrength: Double = 0
    /// 目前境界的逐格圖；沒有圖就是 nil，用靜態圖。
    private(set) var clips: TowerHeroClips?
    /// 讀進來的大招逐格圖；讀不到圖的不在裡面。
    private(set) var skillSheets: [MoveKey: TowerSheet] = [:]
    private var heroRealm: Int?
    private var nextId = 0
    /// 減少動態、低耗電時不放特效與動作，也不震，只跳字；戰鬥照打。
    var isStill = false

    // MARK: 圖

    /// 讀目前境界那一套與練過的功法的圖，讀過的不重讀。讀到一半離開或換了境界，就不留。
    func loadArt(digest: Digest, swing: TowerSwing) async {
        let realmIndex = digest.realm?.standing.realmIndex ?? RencanPortrait.firstRealm
        if heroRealm != realmIndex {
            let latest = await TowerHeroClips.load(realmIndex: realmIndex, swing: swing)
            guard !Task.isCancelled else { return }
            clips = latest
            heroRealm = realmIndex
        }
        await loadSkills(digest.moveCards.filter(\.hasRecords).map(\.move.key))
    }

    func loadSkills(_ keys: [MoveKey]) async {
        for key in keys where skillSheets[key] == nil {
            let sheet = await TowerSkillArt.sheet(key)
            guard !Task.isCancelled else { return }
            skillSheets[key] = sheet
        }
    }

    /// 離開戰場：圖全部放掉。
    func releaseArt() {
        clips = nil
        heroRealm = nil
        skillSheets = [:]
    }

    // MARK: 普通攻擊與換人

    /// 播完的特效拿掉。
    func clearEffects(before time: Double) {
        effects.removeAll { $0.start + $0.seconds < time }
    }

    /// 停下來：還在播的都不播了。
    func stop() {
        effects = []
        flashedCells = 0
    }

    func swing(at time: Double) {
        swungAt = time
    }

    func strike(_ damage: Double, at time: Double) {
        show(.number(damage), at: time)
        react(at: time, weight: Metrics.strikeWeight)
    }

    func fall(at time: Double, isBoss: Bool) {
        moments.defeatedAt = time
        show(.stones(isBoss: isBoss), at: time)
    }

    /// 下一隻上場。關主是掉下來的，落地時震一下。
    func appear(at time: Double, isBoss: Bool) {
        moments = TowerMoments(appearedAt: time)
        guard isBoss, !isStill else { return }
        Task {
            guard await Task.pause(seconds: TowerMotion.dropSeconds) else { return }
            shake(Metrics.landShake)
        }
    }

    /// 大招丟完，關主滑出去。
    func leave(at time: Double) {
        moments.leftAt = time
    }

    // MARK: 大招

    /// 喊招式名、放特效、揮劍，回報幾秒後打中。沒有圖、不放特效時就是現在。
    func cast(_ key: MoveKey, at time: Double, swing: TowerSwing) -> Double {
        let hasArt = !isStill && skillSheets[key] != nil
        let delay = hasArt ? TowerSkillArt.timing.hitSeconds : 0
        if let move = Tables.moves.first(where: { $0.key == key }) {
            show(.callout(move.artName), at: time)
        }
        show(.skill(key), at: time)
        swungAt = time + delay - swing.hitSeconds
        return delay
    }

    /// 打中了：掉的那幾格閃白、跳「−1 格」、畫面震、手機震。打倒關主的那一發牠會飛出去。
    func land(_ blow: TowerBlow, at time: Double) {
        flash(blow.cells)
        shake(blow.isWeakness ? Metrics.weakShake : Metrics.throwShake)
        showHit(blow, at: time)
        if blow.won != nil {
            HapticsService.success()
        } else if blow.isWeakness {
            HapticsService.plate()
        } else {
            HapticsService.light()
        }
    }

    func showHit(_ blow: TowerBlow, at time: Double) {
        show(.cells(blow.cells, isWeakness: blow.isWeakness), at: time)
        if blow.won != nil {
            fall(at: time, isBoss: true)
        } else {
            react(to: blow.key, at: time)
        }
    }

    private func flash(_ cells: Int) {
        flashedCells = cells
        Task {
            guard await Task.pause(seconds: Metrics.flashSeconds) else { return }
            flashedCells = 0
        }
    }

    private func shake(_ strength: Double) {
        guard !isStill else { return }
        shakeStrength = strength
        shakeCount += 1
    }

    private func react(to key: MoveKey, at time: Double) {
        guard !isStill, skillSheets[key] != nil, let art = TowerSkillArt.entry(key) else {
            react(at: time, weight: Metrics.skillWeight)
            return
        }
        moments.reactedAt = time
        moments.reaction = art.reaction
    }

    private func react(at time: Double, weight: Double) {
        guard !isStill else { return }
        moments.hitAt = time
        moments.hitWeight = weight
        moments.hitLean = Double(nextId % 3 - 1)
    }

    private func show(_ kind: TowerEffect.Kind, at time: Double) {
        if isStill {
            switch kind {
            case .number, .cells, .callout:
                break
            case .skill, .stones:
                return
            }
        }
        nextId += 1
        effects.append(
            TowerEffect(id: nextId, kind: kind, start: time, seconds: seconds(of: kind))
        )
    }

    private func seconds(of kind: TowerEffect.Kind) -> Double {
        switch kind {
        case .number:
            return Metrics.numberSeconds
        case .cells:
            return Metrics.cellsSeconds
        case .callout:
            return Metrics.calloutSeconds
        case .skill:
            return TowerSkillArt.timing.seconds
        case .stones:
            return Metrics.stoneSeconds
        }
    }
}
