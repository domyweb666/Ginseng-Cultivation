import Foundation

// 女性版換算（片 B5）。規則與出處在 .vibe/女性版規則.md。
// 男性的數字不動。女性只多一步：把 FFMI 換成「男性等值」再算體魄（Cultivation.swift），
// 不另做女性的門檻，兩邊才不會各自漂移。體脂門檻與功法門檻另有女性的數字（在 Tables）。
// 2026-12-09 改修為制之前，男性等值是拿去查 FFMI 的境界表；境界表現在看修為，男女同一張。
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

    /// 把自己的 FFMI 換成算體魄用的「男性等值」。男性原樣不動。
    /// 女性：16.7 +（FFMI − 14.3）÷ k，k =（22 − 14.3）÷（25 − 16.7）≈ 0.9277。
    public func maleEquivalentFFMI(_ ffmi: Double) -> Double {
        switch self {
        case .male:
            return ffmi
        case .female:
            let offset = ffmi - Tables.femaleBaselineFFMI
            return Tables.maleBaselineFFMI + offset / Sex.femaleScale
        }
    }

    /// k：女性的 FFMI 尺度是男性的幾倍。兩個對齊點之間的距離相除。
    private static let femaleSpan = Tables.femaleCeilingFFMI - Tables.femaleBaselineFFMI
    private static let maleSpan = Tables.maleCeilingFFMI - Tables.maleBaselineFFMI
    private static let femaleScale = femaleSpan / maleSpan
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
