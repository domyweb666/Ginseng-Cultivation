import Foundation

// 跟網頁版一樣「只有男性」的版本。只給測試用，所以不是 public，app 看不到：
// 黃金集與片 B1–B3 的測試寫的時候網頁版從來沒有性別，呼叫端都不帶 sex。
// app 一律呼叫帶 sex 的版本；沒選性別不准算，也不准預設成男（.vibe/女性版規則.md）。
// 境界那幾個（realmOf、nextStageGap、breakthroughs、realmMax）2026-12-09 改修為制後拿掉了：
// 境界的算法不再對網頁版，新的在 Cultivation.swift。

extension Formulas {
    static func moveLevel(move: Move, ratio: Double) -> Int {
        moveLevel(move: move, ratio: ratio, sex: .male)
    }
}

extension Judgement {
    static func liftOutcome(
        new lift: LiftEntry, before lifts: [LiftEntry], measurements: [MeasurementEntry],
        heightCm: Double
    ) throws -> LiftJudgement {
        try liftOutcome(
            new: lift, before: lifts, measurements: measurements, heightCm: heightCm, sex: .male
        )
    }

    static func measurementOutcome(
        new measurement: MeasurementEntry, before measurements: [MeasurementEntry],
        lifts: [LiftEntry], heightCm: Double
    ) throws -> MeasurementJudgement {
        try measurementOutcome(
            new: measurement, before: measurements, lifts: lifts, heightCm: heightCm, sex: .male
        )
    }
}
