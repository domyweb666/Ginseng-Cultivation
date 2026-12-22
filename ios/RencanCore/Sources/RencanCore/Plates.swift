import Foundation

// 記一筆表單上那支槓鈴要掛哪些槓片（2026-12-20 手感層「疊槓片」）。
// 只管畫面上看得到的槓片，不影響任何等級、修為的算法。
// 拆法照健身房的習慣：先扣掉空槓，剩下的一邊一半，從最重的片往下拿。

public enum Plates {
    /// 奧林匹克槓的空槓重量（公斤）。
    public static let barKg: Double = 20
    /// 一片槓片的重量（公斤），由重到輕。
    public static let sizesKg: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]
    /// 一邊最多畫幾片；再重槓上也擺不下，畫面只畫到這裡。
    public static let maximumPerSide = 12
    /// 比大小時的容許誤差，免得 2.5 加了很多次之後差一點點就少拿一片。
    private static let epsilon = 1e-6

    /// 槓的一邊要掛哪些槓片，由內到外、由重到輕。
    /// totalKg 是表單上的重量，barKg 是空槓（引體向上這種額外負重沒有槓，傳 0）。
    /// 重量不到空槓、或不是正常數字時一片都沒有。
    public static func perSide(totalKg: Double, barKg: Double) -> [Double] {
        guard totalKg.isFinite, barKg.isFinite else { return [] }
        var remaining = (totalKg - barKg) / 2
        var plates: [Double] = []
        for size in sizesKg {
            while remaining + epsilon >= size, plates.count < maximumPerSide {
                plates.append(size)
                remaining -= size
            }
        }
        return plates
    }
}
