import RencanCore
import SwiftUI
import UIKit

/// 主角逐格圖的檔案規格。換圖只要換檔案，不用改程式：Resources/TowerHero/hero-r{境界 0 到 5}.webp，
/// 2880×2400 的去背拼圖，每格 480 見方、一列 6 格；前 20 格攻擊、後 9 格待機。
/// 每格停多久、第幾格打到寫在 RencanCore 的 TowerSwing.byRealm，待機來回播（TowerIdle）；
/// 腳底中心在哪、要放大幾倍寫在 TowerHeroFit。
private enum Clip {
    static let namePrefix = "hero-r"
    static let columns = 6
    static let side = 480
}

/// 站的位置與大小，都用靜態圖的寬（妖怪的 0.386 倍）當單位，數字照介面稿。
enum TowerHeroPlace {
    static let unitRatio: CGFloat = 0.386
    /// 沒有逐格圖時的靜態圖（側面拿木劍）：左下角，離左邊多遠、高寬比（297×410）
    static let stillLeading: CGFloat = 14
    static let stillAspect: CGFloat = 410.0 / 297.0
    /// 背對鏡頭的逐格圖：整格多大、腳底中心離螢幕左邊多遠（約三分之一寬）
    static let backSide: CGFloat = 2.6
    static let backFootX: CGFloat = 1.23
}

/// 一境的逐格圖怎麼擺：腳底中心在那一格裡的位置（0 到 1，照 768 見方的原圖量的）、整格要放大幾倍。
/// 每一境在圖裡畫的大小不同，放大之後六境才一樣大。
struct TowerHeroFit {
    let anchor: CGPoint
    let scale: CGFloat

    private static let sourceSide: CGFloat = 768
    /// 元嬰
    private static let large = TowerHeroFit(footX: 398, footY: 722, scale: 1)
    /// 其他五境在圖裡畫得比較小
    private static let small = TowerHeroFit(footX: 384, footY: 723, scale: 1.2)
    /// 照築基、金丹、元嬰、化神、渡劫、飛升
    private static let byRealm = [small, small, large, small, small, small]

    private init(footX: CGFloat, footY: CGFloat, scale: CGFloat) {
        anchor = CGPoint(x: footX / Self.sourceSide, y: footY / Self.sourceSide)
        self.scale = scale
    }

    static func forRealm(_ index: Int) -> TowerHeroFit {
        byRealm.indices.contains(index) ? byRealm[index] : byRealm[0]
    }
}

/// 目前境界那一套逐格圖。只留這一境的（解開約 27 MB），換境界整套換掉，離開戰場就放掉。
struct TowerHeroClips {
    let attack: [UIImage]
    let idle: [UIImage]
    let fit: TowerHeroFit

    /// 沒有圖、格數不對就回 nil，畫面用靜態圖。
    static func load(realmIndex: Int, swing: TowerSwing) async -> TowerHeroClips? {
        let attackCount = swing.frameMilliseconds.count
        let layout = TowerSheet.Layout(
            name: Clip.namePrefix + String(realmIndex), columns: Clip.columns, side: Clip.side,
            count: attackCount + TowerIdle.frameCount
        )
        guard let sheet = await TowerSheet.load(layout) else { return nil }
        return TowerHeroClips(
            attack: Array(sheet.frames.prefix(attackCount)),
            idle: Array(sheet.frames.dropFirst(attackCount)),
            fit: TowerHeroFit.forRealm(realmIndex)
        )
    }
}

/// 戰場上的人蔘精。有這一境的逐格圖就照時間播（出劍播揮劍那一組，揮完或停手播待機），
/// 沒有就用靜態圖揮一下。不自己計時：現在幾點、上一劍什麼時候出的都由戰場那一個時鐘給。
struct TowerHero: View {
    let clips: TowerHeroClips?
    let swing: TowerSwing
    /// 現在、上一劍開始的時間（timeIntervalSinceReferenceDate）；沒揮過是 nil
    let now: Double
    let swungAt: Double?
    let monsterSize: CGFloat
    /// 腳踩的高度
    let footY: CGFloat
    /// 減少動態、低耗電時只放待機第一格
    let isStill: Bool

    var body: some View {
        Group {
            if let clips {
                backView(clips)
            } else {
                stillView
            }
        }
        .accessibilityHidden(true)
    }

    private var unit: CGFloat { monsterSize * TowerHeroPlace.unitRatio }

    private func backView(_ clips: TowerHeroClips) -> some View {
        let side = unit * TowerHeroPlace.backSide * clips.fit.scale
        let anchor = clips.fit.anchor
        return Image(uiImage: frame(clips))
            .resizable()
            .frame(width: side, height: side)
            .position(
                x: unit * TowerHeroPlace.backFootX + side * (1 / 2 - anchor.x),
                y: footY + side * (1 / 2 - anchor.y)
            )
    }

    private func frame(_ clips: TowerHeroClips) -> UIImage {
        guard !isStill else { return clips.idle[0] }
        if let swungAt, let index = swing.frame(at: now - swungAt), index < clips.attack.count {
            return clips.attack[index]
        }
        let rest = (swungAt ?? 0) + swing.seconds
        return clips.idle[TowerIdle.frame(at: now - rest, count: clips.idle.count)]
    }

    private var stillView: some View {
        let height = unit * TowerHeroPlace.stillAspect
        let angle = TowerMotion.swing(now, since: swungAt, hitSeconds: swing.hitSeconds)
        return Image("tower-hero")
            .resizable()
            .frame(width: unit, height: height)
            .rotationEffect(isStill ? .zero : angle, anchor: .bottom)
            .position(x: TowerHeroPlace.stillLeading + unit / 2, y: footY - height / 2)
    }
}
