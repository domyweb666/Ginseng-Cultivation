import RencanCore
import SwiftUI

/// 招式特效的逐格圖資料，一招一筆（規格 2026-12-22，原圖在 .uiux/…/招式特效/說明.md）。
/// 圖是 Resources/TowerSkills/ 的拼圖：2880×480、一列 6 格、每格 480 見方。大小與位置都用妖怪的
/// 邊長當單位。只管畫面：RencanCore 照樣在放招那一拍算傷害，數字、血條、妖怪的反應等到打中格才動。
struct TowerSkillArt {
    let layout: TowerSheet.Layout
    /// 圖寬是妖怪邊長的幾倍
    let width: CGFloat
    /// 圖的下緣離地面多遠，正的是往下
    let drop: CGFloat
    /// 妖怪被打中的樣子
    let reaction: TowerReaction

    /// 每一招同一個節奏：第 3 格（第 150 毫秒）打中。
    static let timing = TowerSwing(
        frameMilliseconds: [70, 80, 130, 110, 100, 90], hitFrame: 2
    )
    private static let side = 480

    private init(name: String, width: CGFloat, drop: CGFloat, reaction: TowerReaction) {
        let count = Self.timing.frameMilliseconds.count
        layout = TowerSheet.Layout(name: name, columns: count, side: Self.side, count: count)
        self.width = width
        self.drop = drop
        self.reaction = reaction
    }

    /// 哪一招用哪一筆。之後招式變多，換掉鍵、多加幾筆就好，畫面不用改。
    static let table = [MoveGroup.legs: legs, .push: push, .pull: pull, .home: home]

    /// 木樁從地板竄出來，把妖怪頂起來
    private static let legs = TowerSkillArt(
        name: "fx-legs", width: 1.02, drop: 0.07,
        reaction: TowerReaction(scaleX: 0.92, scaleY: 0.92, rise: 0.29, degrees: 5)
    )
    /// 大金掌印
    private static let push = TowerSkillArt(
        name: "fx-push", width: 0.86, drop: -0.08,
        reaction: TowerReaction(scaleX: 0.84, scaleY: 0.84, rise: 0.02, degrees: -4)
    )
    /// 一座小石山砸下去
    private static let pull = TowerSkillArt(
        name: "fx-pull", width: 0.94, drop: -0.24,
        reaction: TowerReaction(scaleX: 1.2, scaleY: 0.55, rise: 0, degrees: 0)
    )
    /// 虎掌從上面拍下來
    private static let home = TowerSkillArt(
        name: "fx-home", width: 0.84, drop: -0.22,
        reaction: TowerReaction(scaleX: 1.2, scaleY: 0.58, rise: 0, degrees: 0)
    )

    /// 表上有圖的都讀進來；沒圖的那一招不在裡面。
    static func loadAll() async -> [MoveGroup: TowerSheet] {
        var sheets: [MoveGroup: TowerSheet] = [:]
        for (group, art) in table {
            sheets[group] = await TowerSheet.load(art.layout)
        }
        return sheets
    }

    func frame(in places: TowerPlaces) -> CGRect {
        let side = places.monsterSize * width
        let bottom = places.floorY + places.monsterSize * drop
        let left = places.monsterCenter.x - side / 2
        return CGRect(x: left, y: bottom - side, width: side, height: side)
    }
}
