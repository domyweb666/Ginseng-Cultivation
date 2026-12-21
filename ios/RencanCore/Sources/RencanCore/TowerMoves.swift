import Foundation

// 練過的每一門功法都是一招，2026-12-22 多米定的。同一排輪流放，只影響畫面：傷害、冷卻、級數上限
// 都還是一排算一份（Tower.swift、TowerBattle.swift），所以輪到哪一門不寫進存檔。

public enum TowerMoves {
    /// 這一排練過的功法，照 Tables.moves 的順序。
    public static func trained(_ group: MoveGroup, in cards: [MoveCard]) -> [Move] {
        let keys = Set(cards.filter(\.hasRecords).map(\.move.key))
        return Tables.moves.filter { $0.group == group && keys.contains($0.key) }
    }

    /// 已經放過 casts 次，接下來輪到哪一門；一門都沒練過是 nil。
    public static func next(in moves: [Move], after casts: Int) -> Move? {
        guard !moves.isEmpty else { return nil }
        return moves[max(0, casts) % moves.count]
    }

    /// 圓鈕上那一個字，十九門都不一樣。
    public static func glyph(_ key: MoveKey) -> String {
        glyphs[key] ?? ""
    }

    private static let glyphs = [legs, legsMore, push, pull, home, homeMore]
        .reduce(into: [MoveKey: String]()) { $0.merge($1) { first, _ in first } }
    private static let legs = [MoveKey.squat: "樁", .frontSquat: "鼎", .hipThrust: "橋"]
    private static let legsMore = [MoveKey.romanianDeadlift: "海"]
    private static let push = [MoveKey.bench: "掌", .ohp: "托", .inclineBench: "月", .dip: "柱"]
    private static let pull = [MoveKey.dead: "拔", .row: "弓", .pull: "雲", .curl: "丹"]
    private static let home = [MoveKey.pushUp: "虎", .sitUp: "鯉", .airSquat: "山", .lunge: "步"]
    private static let homeMore = [MoveKey.gluteBridge: "拱", .superman: "鵬", .plank: "鐵"]
}
