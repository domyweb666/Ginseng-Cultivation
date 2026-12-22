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
    /// 關主從多高掉下來（妖怪邊長的倍數）
    static let dropRatio: CGFloat = 1.6
    /// 關主被打倒：壓扁、彈起來、翻著飛出去，三段各走到幾成；飛完就不見
    static let flySquash = TowerPose(scaleX: 1.25, scaleY: 0.6)
    static let flyBounce = TowerPose(scaleX: 1.05, scaleY: 1.05, offsetY: -60, degrees: -14)
    static let flyAway = TowerPose(
        scaleX: 0.25, scaleY: 0.25, offsetX: 160, offsetY: -430, degrees: 400
    )
    static let flySquashShare: Double = 0.16
    static let flyBounceShare: Double = 0.4
    static let flyAwayShare: Double = 0.95
    /// 招式打中：幾秒、走到幾成到位、停到幾成再回來
    static let reactionSeconds: Double = 0.44
    static let reactionArrive: Double = 0.25
    static let reactionLeave: Double = 0.55
    /// 震一下：來回幾步，每步走到震幅的幾成；上下只有左右的六成
    static let shakeStepSeconds: Double = 0.043
    static let shakeRise: Double = -0.6
}

/// 妖怪這一刻的樣子。
struct TowerPose: Equatable {
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var degrees: Double = 0
    var opacity: Double = 1

    /// 從這個樣子走到另一個樣子，走了幾成（0 到 1）。
    func moving(to other: TowerPose, share: Double) -> TowerPose {
        TowerPose(
            scaleX: scaleX + (other.scaleX - scaleX) * share,
            scaleY: scaleY + (other.scaleY - scaleY) * share,
            offsetX: offsetX + (other.offsetX - offsetX) * share,
            offsetY: offsetY + (other.offsetY - offsetY) * share,
            degrees: degrees + (other.degrees - degrees) * share,
            opacity: opacity + (other.opacity - opacity) * share
        )
    }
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
    /// 打得多重
    var hitWeight: Double = 0
    /// 往哪邊歪，-1 到 1
    var hitLean: Double = 0
    /// 有特效圖的招式打中的時間與樣子
    var reactedAt: Double?
    var reaction: TowerReaction?
    var defeatedAt: Double?
}

/// 從「什麼時候發生的」換算成「現在長什麼樣」。沒有狀態，同一個時間永遠算出同一個樣子。
enum TowerMotion {
    /// 關主從上面掉下來要幾秒
    static let dropSeconds: Double = 0.4
    /// 關主被打倒飛出去要幾秒
    static let flySeconds: Double = 0.9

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

    static func pose(_ now: Double, moments: TowerMoments, side: CGFloat) -> TowerPose {
        if let defeatedAt = moments.defeatedAt, now >= defeatedAt {
            return flying(now, since: defeatedAt)
        }
        var pose = TowerPose()
        if let share = progress(now, since: moments.appearedAt, seconds: dropSeconds) {
            pose.offsetY = -side * Metrics.dropRatio * (1 - share * share)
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

    /// 關主被打倒：壓扁、彈起來，再翻著飛出畫面。
    private static func flying(_ now: Double, since start: Double) -> TowerPose {
        guard let share = progress(now, since: start, seconds: flySeconds),
            share < Metrics.flyAwayShare
        else { return TowerPose(opacity: 0) }
        if share < Metrics.flySquashShare {
            return TowerPose().moving(to: Metrics.flySquash, share: share / Metrics.flySquashShare)
        }
        if share < Metrics.flyBounceShare {
            let length = Metrics.flyBounceShare - Metrics.flySquashShare
            let part = (share - Metrics.flySquashShare) / length
            return Metrics.flySquash.moving(to: Metrics.flyBounce, share: part)
        }
        let length = Metrics.flyAwayShare - Metrics.flyBounceShare
        let part = (share - Metrics.flyBounceShare) / length
        return Metrics.flyBounce.moving(to: Metrics.flyAway, share: part)
    }
}

/// 震一下的進度：這一刻在震幅的幾成，正的往右。
private struct TowerShakeStep {
    var share: Double = 0
}

/// 打中關主、關主落地時整個戰場左右晃幾下（0.26 秒）。後面墊的是深棕色，露出來的邊不顯眼。
/// 減少動態、低耗電時 TowerShow 不會加 count，這裡就不動。
struct TowerShaking: ViewModifier {
    let count: Int
    let strength: Double

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: TowerShakeStep(), trigger: count) { view, step in
            view.offset(
                x: strength * step.share, y: strength * step.share * Metrics.shakeRise
            )
        } keyframes: { _ in
            KeyframeTrack(\.share) {
                LinearKeyframe(1, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(-1, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0.7, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(-0.6, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0.3, duration: Metrics.shakeStepSeconds)
                LinearKeyframe(0, duration: Metrics.shakeStepSeconds)
            }
        }
    }
}
