import Foundation

// 主角揮劍的逐格動畫播到第幾格，2026-12-22。圖在 app 那邊，這裡只有時間換算，才測得到。
// 傷害照拍子算（TowerBattle），這裡只決定那個數字什麼時候跳出來：等劍真的打中的那一格。

/// 一組逐格動畫：幾格、每秒幾格、第幾格打中（0 起；待機沒有打中的那一格，給 0）。
public struct TowerSwing: Equatable {
    public let frameCount: Int
    public let framesPerSecond: Double
    public let hitFrame: Int

    public init(frameCount: Int, framesPerSecond: Double, hitFrame: Int) {
        self.frameCount = max(1, frameCount)
        self.framesPerSecond = max(1, framesPerSecond)
        self.hitFrame = max(0, min(max(1, frameCount) - 1, hitFrame))
    }

    /// 整組播一次要幾秒。
    public var seconds: Double { Double(frameCount) / framesPerSecond }

    /// 開始揮之後幾秒打中。
    public var hitSeconds: Double { Double(hitFrame) / framesPerSecond }

    /// 幾拍揮一次：動畫比一拍長就隔幾拍才揮，中間幾拍的傷害併進下一次打中時的數字。
    public var beatsPerSwing: Int {
        let beats = seconds / TowerTables.beatSeconds * (1 - TowerForce.tolerance)
        return max(1, Int(beats.rounded(.up)))
    }

    /// 開始之後 elapsed 秒播第幾格。循環的會一直輪；只播一次的播完回 nil。
    public func frame(at elapsed: Double, loops: Bool) -> Int? {
        guard elapsed.isFinite, elapsed >= 0 else { return loops ? 0 : nil }
        guard loops || elapsed < seconds else { return nil }
        let turn = elapsed.truncatingRemainder(dividingBy: seconds)
        return min(frameCount - 1, Int(turn * framesPerSecond))
    }
}
