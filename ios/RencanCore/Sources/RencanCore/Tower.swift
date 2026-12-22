import Foundation

// 打贏關主之後往上走，2026-12-23 改版：小怪自動打、離線結算、靈石都拿掉了，只剩關主。
// 存檔在 TowerProgress.swift，大招怎麼來在 TowerCharges.swift，表與數值在 TowerTables.swift，
// 開著畫面時一拍一拍走的那一套在 TowerBattle.swift，園子（練完種下、隔天收成）在 Garden.swift。

/// 打贏一隻關主拿到的東西；多半的關主兩樣都沒有。
public struct TowerReward: Equatable {
    /// 新的一種土：每一區的第一隻關主給，第二輪起不給（七種都拿到了）。
    public let soil: GardenSoil?
    /// 每打倒 5 隻送一件還沒有的擺設。
    public let decor: TowerDecor?
}

enum TowerEngine {
    /// 打贏關主：進圖鑑，往上一層；十層換下一區，六區換下一輪。
    static func defeatBoss(_ progress: inout TowerProgress) -> TowerReward {
        let zone = TowerTables.clampedZone(progress.zone)
        let isFirstOfZone = progress.round == 0 && progress.floor == 0
        // 菜園土是第 0 種，所以第幾區的關主給的土要往後數一格
        let soil = isFirstOfZone ? GardenTables.soil(zone + 1) : nil
        let bossCode = TowerTables.zones[zone].bossCode
        if !progress.seenCodes.contains(bossCode) {
            progress.seenCodes.append(bossCode)
        }
        progress.bossCells = TowerTables.bossCells
        progress.bossHits = [:]
        climb(&progress, from: zone)
        let decor = nextDecor(progress)
        if let decor {
            progress.ownedDecor.append(decor.code)
        }
        return TowerReward(soil: soil, decor: decor)
    }

    private static func climb(_ progress: inout TowerProgress, from zone: Int) {
        progress.floor += 1
        guard progress.floor >= TowerTables.floorsPerZone else { return }
        progress.floor = 0
        progress.zone = zone + 1
        guard progress.zone >= TowerTables.zoneCount else { return }
        progress.zone = 0
        progress.round += 1
    }

    /// 一層一隻關主，所以往上走完的 floorIndex 就是打倒的總數。
    private static func nextDecor(_ progress: TowerProgress) -> TowerDecor? {
        guard progress.floorIndex % TowerTables.bossesPerDecor == 0 else { return nil }
        return TowerTables.decor.first { !progress.ownedDecor.contains($0.code) }
    }
}
