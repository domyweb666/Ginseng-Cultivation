import CoreGraphics
import SwiftUI

/// 每個動作幾秒、動多少，數字照介面稿。
private enum Metrics {
    /// 靜態圖：砍到之前先往後收，最後這幾秒往前揮；砍到之後幾秒回正
    static let swingForward: Double = 0.1
    static let swingReturn: Double = 0.25
    static let backDegrees: Double = -8
    static let hitDegrees: Double = 16
    static let squashSeconds: Double = 0.24
    static let squashPeak: Double = 0.3
    static let squashWide: Double = 0.08
    static let squashShort: Double = 0.1
    static let squashDegrees: Double = 2.5
    static let defeatSeconds: Double = 0.42
    static let defeatPeak: Double = 0.3
    static let defeatWide: Double = 0.15
    static let defeatShort: Double = 0.3
    static let defeatScale: Double = 0.4
    static let defeatRise: CGFloat = -30
    static let appearSeconds: Double = 0.2
    static let appearScale: Double = 0.7
    static let dropSeconds: Double = 0.4
    /// 關主從多高掉下來（妖怪邊長的倍數）
    static let dropRatio: CGFloat = 1.6
    /// 招式打中：幾秒、走到幾成到位、停到幾成再回來
    static let reactionSeconds: Double = 0.44
    static let reactionArrive: Double = 0.25
    static let reactionLeave: Double = 0.55
}

/// 妖怪這一刻的樣子。
struct TowerPose: Equatable {
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var degrees: Double = 0
    var opacity: Double = 1
}

/// 被某一招打中時妖怪變成的樣子，以底部中央為準。
struct TowerReaction: Equatable, Decodable {
    let scaleX: CGFloat
    let scaleY: CGFloat
    /// 往右、往上多少（妖怪邊長的倍數）
    let shift: CGFloat
    let rise: CGFloat
    let degrees: Double
}

/// 妖怪身上最近發生的事與時間（timeIntervalSinceReferenceDate）。
struct TowerMoments: Equatable {
    var appearedAt: Double = 0
    var hitAt: Double?
    /// 打得多重：普攻 0.7、招式 1.6
    var hitWeight: Double = 0
    /// 往哪邊歪，-1 到 1
    var hitLean: Double = 0
    /// 招式打中的時間與樣子；普通攻擊不會蓋掉它
    var reactedAt: Double?
    var reaction: TowerReaction?
    var defeatedAt: Double?
}

/// 從「什麼時候發生的」換算成「現在長什麼樣」。沒有狀態，同一個時間永遠算出同一個樣子。
enum TowerMotion {
    /// 0 到 1：這段動作走了幾成；還沒開始或已經走完回 nil。
    static func progress(_ now: Double, since start: Double?, seconds: Double) -> Double? {
        guard let start, now >= start, now < start + seconds else { return nil }
        return (now - start) / seconds
    }

    /// 0 → 1 → 0，在 peak 那個時間點最大。
    static func bump(_ share: Double, peak: Double) -> Double {
        share < peak ? share / peak : (1 - share) / (1 - peak)
    }

    /// 靜態圖揮劍：慢慢往後收、一下往前揮、回正。hitSeconds 是開始揮之後幾秒砍到。
    static func swing(_ now: Double, since start: Double?, hitSeconds: Double) -> Angle {
        guard let start, now >= start else { return .zero }
        let elapsed = now - start
        let forwardAt = max(0, hitSeconds - Metrics.swingForward)
        if elapsed < forwardAt {
            return .degrees(Metrics.backDegrees * elapsed / forwardAt)
        }
        if elapsed < hitSeconds {
            let part = (elapsed - forwardAt) / Metrics.swingForward
            return .degrees(Metrics.backDegrees + (Metrics.hitDegrees - Metrics.backDegrees) * part)
        }
        let rest = max(0, 1 - (elapsed - hitSeconds) / Metrics.swingReturn)
        return .degrees(Metrics.hitDegrees * rest)
    }

    static func pose(
        _ now: Double, moments: TowerMoments, isBoss: Bool, side: CGFloat
    ) -> TowerPose {
        if let defeatedAt = moments.defeatedAt, now >= defeatedAt {
            return defeated(now, since: defeatedAt)
        }
        var pose = TowerPose()
        let entry = isBoss ? Metrics.dropSeconds : Metrics.appearSeconds
        if let share = progress(now, since: moments.appearedAt, seconds: entry) {
            if isBoss {
                pose.offsetY = -side * Metrics.dropRatio * (1 - share * share)
            } else {
                let scale = Metrics.appearScale + (1 - Metrics.appearScale) * share
                pose.scaleX = scale
                pose.scaleY = scale
                pose.opacity = share
            }
            return pose
        }
        let reacted = progress(now, since: moments.reactedAt, seconds: Metrics.reactionSeconds)
        if let reaction = moments.reaction, let reacted {
            return reacting(reaction, share: reacted, side: side)
        }
        if let share = progress(now, since: moments.hitAt, seconds: Metrics.squashSeconds) {
            let push = bump(share, peak: Metrics.squashPeak) * moments.hitWeight
            pose.scaleX = 1 + Metrics.squashWide * push
            pose.scaleY = 1 - Metrics.squashShort * push
            pose.degrees = Metrics.squashDegrees * moments.hitLean * push
        }
        return pose
    }

    /// 招式打中：很快到位、停一下、再回來。
    private static func reacting(
        _ reaction: TowerReaction, share: Double, side: CGFloat
    ) -> TowerPose {
        let part: Double
        if share < Metrics.reactionArrive {
            part = share / Metrics.reactionArrive
        } else if share < Metrics.reactionLeave {
            part = 1
        } else {
            part = (1 - share) / (1 - Metrics.reactionLeave)
        }
        return TowerPose(
            scaleX: 1 + (reaction.scaleX - 1) * part, scaleY: 1 + (reaction.scaleY - 1) * part,
            offsetX: side * reaction.shift * part, offsetY: -side * reaction.rise * part,
            degrees: reaction.degrees * part
        )
    }

    /// 打倒：先壓扁，再往上縮掉。
    private static func defeated(_ now: Double, since start: Double) -> TowerPose {
        var pose = TowerPose()
        guard let share = progress(now, since: start, seconds: Metrics.defeatSeconds) else {
            pose.opacity = 0
            return pose
        }
        if share < Metrics.defeatPeak {
            let part = share / Metrics.defeatPeak
            pose.scaleX = 1 + Metrics.defeatWide * part
            pose.scaleY = 1 - Metrics.defeatShort * part
            return pose
        }
        let part = (share - Metrics.defeatPeak) / (1 - Metrics.defeatPeak)
        let wide = 1 + Metrics.defeatWide
        let short = 1 - Metrics.defeatShort
        pose.scaleX = wide + (Metrics.defeatScale - wide) * part
        pose.scaleY = short + (Metrics.defeatScale - short) * part
        pose.offsetY = Metrics.defeatRise * part
        pose.opacity = 1 - part
        return pose
    }
}
