import RencanCore

private enum Metrics {
    /// 特效的位置散開用：黃金比例的小數部分，連續的編號不會落在一起，也不用亂數
    static let scatter = 0.618_034
}

/// 戰場上一個會自己消失的東西：傷害數字、大招特效與招式名、「−1 格」、飛走的靈石。
struct TowerEffect: Identifiable, Equatable {
    enum Kind: Equatable {
        case number(Double)
        /// 大招打掉關主幾格
        case cells(Int, isWeakness: Bool)
        case skill(MoveKey)
        /// 直排的招式名
        case callout(String)
        case stones(isBoss: Bool)
    }

    let id: Int
    let kind: Kind
    /// 什麼時候開始（timeIntervalSinceReferenceDate），可以是稍後：等劍打中的那一格
    let start: Double
    let seconds: Double

    var isSkill: Bool {
        if case .skill = kind { return true }
        return false
    }

    /// 0 到 1，每一個編號固定一個值，位置散開用。
    func spread(_ salt: Int = 0) -> Double {
        (Double(id * (salt + 1)) * Metrics.scatter).truncatingRemainder(dividingBy: 1)
    }
}

/// 丟出去、還沒打中的一發。輸贏在丟的那一刻就由 TowerBattle 算好了，畫面排隊一發一發打給人看。
struct TowerBlow: Equatable {
    let key: MoveKey
    /// 打掉幾格（弱點兩格；關主只剩一格就只有一格）
    let cells: Int
    let isWeakness: Bool
    /// 這一發打倒了關主才有，關主飛走之後出這張卡
    var won: TowerCard?
}

/// 疊在戰場上的卡。卡開著的時候後面照樣在打。
enum TowerCard: Equatable {
    case won(cleared: TowerProgress, stones: Int)
    case returned(TowerRun)
}
