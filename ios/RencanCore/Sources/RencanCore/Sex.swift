import Foundation

// 女性版（片 B5）。規則與出處在 .vibe/女性版規則.md。
// 體魄 2026-12-10 改第三代：女性查自己的參考表（Tables.femalePhysiqueReference），
// 不再把 FFMI 換成男性等值。體脂門檻與功法門檻另有女性的數字（在 Tables）。
// 沒選性別不准算，所以凡是跟性別有關的函式，sex 都沒有預設值。

public enum Sex: String, CaseIterable {
    case male
    case female

    /// 體脂超過這個百分比顯示「根基不穩」，那次量測不算進體魄。男 20、女 27。
    public var bodyFatStableThresholdPercent: Double {
        switch self {
        case .male:
            return Tables.bodyFatStableThresholdPercent
        case .female:
            return Tables.femaleBodyFatStableThresholdPercent
        }
    }

    /// 天梯上六境的 FFMI 參考範圍的五個切點（Tables.maleRealmReferenceFFMI）。
    public var realmReferenceFFMI: [Double] {
        switch self {
        case .male:
            return Tables.maleRealmReferenceFFMI
        case .female:
            return Tables.femaleRealmReferenceFFMI
        }
    }

    /// 算體魄查的參考表（Formulas.physiqueShare）。
    public var physiqueReference: [PhysiqueReferencePoint] {
        switch self {
        case .male:
            return Tables.malePhysiqueReference
        case .female:
            return Tables.femalePhysiqueReference
        }
    }
}

extension Move {
    /// 這門功法的五階門檻。女性另有一組（.vibe/女性版規則.md 第三節）。
    public func thresholds(for sex: Sex) -> [Double] {
        switch sex {
        case .male:
            return thresholds
        case .female:
            return femaleThresholds
        }
    }
}
