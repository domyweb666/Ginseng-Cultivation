import RencanCore
import SwiftUI
import UIKit

/// 主角逐格動畫的檔案規格。換圖只要照規則放檔案，不用改程式：
/// 檔名 hero-r{境界 0 到 5}-attack-{00 起}.png（揮劍）、hero-r{境界}-idle-{00 起}.png（待機），
/// 放 Resources/TowerHero/，正方形去背 PNG（768 見方），編號連續（中間缺號，後面的就不讀）。
/// 揮劍的格數要跟 RencanCore 的 TowerSwing.byRealm 那一境一樣多，每格停多久、第幾格砍到都寫在那裡；
/// 待機來回播、每秒 6 格（TowerIdle）。腳底中心在哪、要放大幾倍，每一境一筆，在 TowerHeroFit。
private enum Clip {
    static let attackName = "attack"
    static let idleName = "idle"
    static let numberFormat = "%02d"
    /// 待機最多讀幾格，放錯檔案也不會把記憶體吃光
    static let maximumIdleFrames = 16
    /// 讀進來先縮到這麼大再留著：29 格 768 見方要 68 MB，縮到 600 是 41 MB
    static let keptSide: CGFloat = 600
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

/// 一境的逐格圖怎麼擺：腳底中心在那一格裡的位置（0 到 1）、整格要放大幾倍。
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

/// 目前境界那一套逐格圖。只留這一境的，換境界整套丟掉重讀；直接讀檔、不進系統的圖片快取。
struct TowerHeroClips {
    let attack: [UIImage]
    let idle: [UIImage]
    let fit: TowerHeroFit

    /// 讀這一境的兩組圖並先解碼好。揮劍的格數跟節奏表對不上、或少一組，就當作沒有，畫面用靜態圖。
    static func load(realmIndex: Int, swing: TowerSwing) async -> TowerHeroClips? {
        let count = swing.frameMilliseconds.count
        let attack = await frames(realmIndex, action: Clip.attackName, limit: count)
        guard attack.count == count else { return nil }
        let idle = await frames(
            realmIndex, action: Clip.idleName, limit: Clip.maximumIdleFrames
        )
        guard !idle.isEmpty else { return nil }
        return TowerHeroClips(
            attack: attack, idle: idle, fit: TowerHeroFit.forRealm(realmIndex)
        )
    }

    private static func frames(_ realmIndex: Int, action: String, limit: Int) async -> [UIImage] {
        let size = CGSize(width: Clip.keptSide, height: Clip.keptSide)
        var images: [UIImage] = []
        for index in 0..<limit {
            let name = "hero-r\(realmIndex)-\(action)-" + String(format: Clip.numberFormat, index)
            guard let path = Bundle.main.path(forResource: name, ofType: "png"),
                let image = UIImage(contentsOfFile: path)
            else { break }
            images.append(await image.byPreparingThumbnail(ofSize: size) ?? image)
        }
        return images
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
