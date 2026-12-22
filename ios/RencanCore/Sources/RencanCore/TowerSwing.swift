import Foundation

// 主角揮劍的節奏，2026-12-22。丟大招時揮一次，砍到的那一格大招打中；12-23 起沒有普通攻擊了。
// 圖在 app 那邊，這裡只有時間，才測得到。

/// 揮一次劍：每一格停多久、第幾格砍到。每一境可以不一樣，換動畫時改 byRealm 那張表。
public struct TowerSwing: Equatable {
    /// 每一格停幾毫秒，加起來要是 100 的倍數（一拍是 0.1 秒）。
    public let frameMilliseconds: [Int]
    /// 砍到的那一格，從 0 起。
    public let hitFrame: Int

    public init(frameMilliseconds: [Int], hitFrame: Int) {
        let frames = frameMilliseconds.map { max(1, $0) }
        self.frameMilliseconds = frames.isEmpty ? [TowerSwing.beatMilliseconds] : frames
        self.hitFrame = max(0, min(self.frameMilliseconds.count - 1, hitFrame))
    }

    /// 2026-12-22 元嬰那一支背面斜砍：20 格、1.2 秒，第 11 格（540 毫秒）砍到。
    public static let standard = TowerSwing(
        frameMilliseconds: opening + follow, hitFrame: opening.count
    )
    private static let opening = [70, 60, 70, 80, 60, 50, 35, 35, 40, 40]
    private static let follow = [50, 50, 60, 70, 80, 70, 70, 70, 70, 70]

    /// 六境各自的揮劍，照築基到飛升。現在都用同一套，之後哪一境的動畫不同就換那一格。
    public static let byRealm = Array(repeating: standard, count: Tables.realms.count)

    /// 還沒有境界、離譜的序號用第一境那一套。
    public static func forRealm(_ index: Int?) -> TowerSwing {
        guard let index, byRealm.indices.contains(index) else { return byRealm[0] }
        return byRealm[index]
    }

    public var milliseconds: Int { frameMilliseconds.reduce(0, +) }

    /// 揮一次要幾秒。
    public var seconds: Double { Double(milliseconds) / TowerSwing.millisecondsPerSecond }

    /// 開始揮之後幾秒砍到。
    public var hitSeconds: Double {
        let before = frameMilliseconds.prefix(hitFrame).reduce(0, +)
        return Double(before) / TowerSwing.millisecondsPerSecond
    }

    /// 揮一次佔幾拍；砍到落在第幾拍（從 0 起，不滿一拍的零頭由畫面自己等）。
    public var beats: Int { max(1, milliseconds / TowerSwing.beatMilliseconds) }
    public var hitBeat: Int {
        min(beats - 1, Int(hitSeconds / TowerTables.beatSeconds + TowerSwing.tolerance))
    }

    /// 砍中的那一拍，比動畫砍到的那一格早幾秒（拍子只到 0.1 秒）。
    /// 畫面把揮劍的起點往前挪這麼多，扣血、數字、砍到的那一格就在同一刻。
    public var headStart: Double {
        max(0, hitSeconds - Double(hitBeat) * TowerTables.beatSeconds)
    }

    /// 開始揮之後 elapsed 秒播第幾格；還沒開始或揮完了回 nil。
    public func frame(at elapsed: Double) -> Int? {
        guard elapsed >= 0, elapsed < seconds else { return nil }
        var left = elapsed * TowerSwing.millisecondsPerSecond
        for (index, length) in frameMilliseconds.enumerated() {
            left -= Double(length)
            if left < 0 { return index }
        }
        return frameMilliseconds.count - 1
    }

    private static let beatMilliseconds = 100
    /// 浮點數除出來的誤差放這麼寬，剛好整拍的時候才不會少算一拍。
    private static let tolerance = 1e-9
    private static let millisecondsPerSecond: Double = 1000
}

/// 待機：來回播（1 2 3 2 1），每秒 6 格。
public enum TowerIdle {
    public static let framesPerSecond: Double = 6
    /// 每一境的待機都是 9 格，接在攻擊那幾格後面。
    public static let frameCount = 9

    /// 第 elapsed 秒播第幾格。
    public static func frame(at elapsed: Double, count: Int) -> Int {
        guard count > 1, elapsed.isFinite, elapsed > 0 else { return 0 }
        let lap = Double(2 * (count - 1))
        let step = Int((elapsed * framesPerSecond).truncatingRemainder(dividingBy: lap))
        return step < count ? step : 2 * (count - 1) - step
    }
}
