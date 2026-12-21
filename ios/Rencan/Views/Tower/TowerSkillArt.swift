import RencanCore
import SwiftUI

/// 四招特效的逐格圖資料，一招一筆。換圖只要放 Resources/TowerSkills/ 的拼圖、改這張表：
/// 格數與每格毫秒、打中格、對準哪裡、相對妖怪多大。傷害數字與妖怪震一下等到打中格。
/// 打中格要在 0.4 秒以內：打倒之後 0.5 秒就換下一隻，太晚會打在新的那一隻身上。
struct TowerSkillArt {
    /// 整格的哪裡對到妖怪的哪裡。
    enum Anchor {
        /// 格子中心對妖怪中心
        case monsterCenter
        /// 格子底邊中間對妖怪腳下
        case ground
    }

    let layout: TowerSheet.Layout
    let timing: TowerSwing
    let anchor: Anchor
    /// 整格邊長是妖怪的幾倍
    let sizeRatio: CGFloat

    private static let columns = 6
    private static let side = 480
    /// 圖還在重畫（2026-12-22），節奏先放一套；拼圖沒放之前用不到。
    private static let draftTiming = TowerSwing(
        frameMilliseconds: Array(repeating: 50, count: 10), hitFrame: 4
    )

    private init(name: String, timing: TowerSwing, anchor: Anchor, sizeRatio: CGFloat) {
        layout = TowerSheet.Layout(
            name: name, columns: Self.columns, side: Self.side,
            count: timing.frameMilliseconds.count
        )
        self.timing = timing
        self.anchor = anchor
        self.sizeRatio = sizeRatio
    }

    static func entry(_ group: MoveGroup) -> TowerSkillArt {
        switch group {
        case .legs:
            return TowerSkillArt(
                name: "skill-legs", timing: draftTiming, anchor: .ground, sizeRatio: 1
            )
        case .push:
            return TowerSkillArt(
                name: "skill-push", timing: draftTiming, anchor: .monsterCenter, sizeRatio: 1
            )
        case .pull:
            return TowerSkillArt(
                name: "skill-pull", timing: draftTiming, anchor: .monsterCenter, sizeRatio: 1
            )
        case .home:
            return TowerSkillArt(
                name: "skill-home", timing: draftTiming, anchor: .monsterCenter, sizeRatio: 1
            )
        }
    }

    /// 四招有圖的都讀進來；沒圖的那一招不在裡面。
    static func loadAll() async -> [MoveGroup: TowerSheet] {
        var sheets: [MoveGroup: TowerSheet] = [:]
        for group in MoveGroup.allCases {
            sheets[group] = await TowerSheet.load(entry(group).layout)
        }
        return sheets
    }

    func frame(in places: TowerPlaces) -> CGRect {
        let side = places.monsterSize * sizeRatio
        let center = places.monsterCenter
        let top = anchor == .ground ? places.floorY - side : center.y - side / 2
        return CGRect(x: center.x - side / 2, y: top, width: side, height: side)
    }
}
