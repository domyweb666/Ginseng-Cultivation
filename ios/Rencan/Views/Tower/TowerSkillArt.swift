import RencanCore
import SwiftUI

/// 招式特效的逐格圖資料，一門功法一筆（規格 2026-12-22，原圖在 .uiux/…/招式特效/說明.md）。
/// 數字在 Resources/TowerSkills/TowerSkills.json，圖是同一個資料夾的 fx-{功法代號}.webp：
/// 2880×480、一列 6 格、每格 480 見方。大小與位置都用妖怪的邊長當單位。只管畫面：
/// RencanCore 照樣在放招那一拍算傷害，數字、血條、妖怪的反應等到打中格才動。
struct TowerSkillArt: Decodable {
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
    private static let filePrefix = "fx-"

    /// 功法代號對到那一筆。讀不到就是空的，招式只跳數字；檢查線的測試會看十九門都在。
    private static let table: [String: TowerSkillArt] = {
        guard let url = Bundle.main.url(forResource: "TowerSkills", withExtension: "json") else {
            return [:]
        }
        do {
            return try JSONDecoder().decode(
                [String: TowerSkillArt].self, from: Data(contentsOf: url)
            )
        } catch {
            return [:]
        }
    }()

    static func entry(_ key: MoveKey) -> TowerSkillArt? {
        table[key.rawValue]
    }

    /// 讀這一門的拼圖，一張解開約 5.5 MB。
    static func sheet(_ key: MoveKey) async -> TowerSheet? {
        let count = timing.frameMilliseconds.count
        return await TowerSheet.load(
            TowerSheet.Layout(
                name: filePrefix + key.rawValue, columns: count, side: side, count: count
            )
        )
    }

    func frame(in places: TowerPlaces) -> CGRect {
        let side = places.monsterSize * width
        let bottom = places.floorY + places.monsterSize * drop
        let left = places.monsterCenter.x - side / 2
        return CGRect(x: left, y: bottom - side, width: side, height: side)
    }
}
