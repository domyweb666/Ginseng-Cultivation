import Foundation

// 每一門功法都是一招，2026-12-22 多米定的。大招從哪一門來、丟出去就是哪一門。

public enum TowerMoves {
    /// 這一排練過的功法，照 Tables.moves 的順序。
    public static func trained(_ group: MoveGroup, in cards: [MoveCard]) -> [Move] {
        let keys = Set(cards.filter(\.hasRecords).map(\.move.key))
        return Tables.moves.filter { $0.group == group && keys.contains($0.key) }
    }

    /// 存檔裡記的那一門（MoveKey 的 rawValue）是哪一門功法、哪一排；不認得的是 nil。
    static func move(_ code: String) -> Move? { movesByCode[code] }
    static func group(of code: String) -> MoveGroup? { movesByCode[code]?.group }

    private static let movesByCode = Tables.moves.reduce(into: [String: Move]()) { table, move in
        table[move.key.rawValue] = move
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
