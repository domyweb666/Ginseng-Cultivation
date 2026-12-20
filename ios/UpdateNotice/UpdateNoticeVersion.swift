import Foundation

/// 版本號比較。只用 Foundation，Linux 上也能跑測試（ios/Package.swift）。
///
/// 規則：用「.」切開，每一段當整數逐段比，缺的段當 0。
/// 所以 1.10 大於 1.9、1.2 等於 1.2.0。有任何一段不是數字（1.2b、空字串、1..2）就當作比不了。
enum UpdateNoticeVersion {
    /// 把「1.2.0」拆成 [1, 2, 0]。有一段不是純數字就回 nil。
    static func parts(_ text: String) -> [Int]? {
        let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
        var numbers: [Int] = []
        for piece in pieces {
            // 只收 0 到 9。Int() 自己會收「+1」「-1」，全形數字 isNumber 也是 true，都要擋掉
            guard !piece.isEmpty, piece.allSatisfy({ $0.isASCII && $0.isNumber }) else {
                return nil
            }
            // 數字長到放不進 Int 的也當作比不了
            guard let number = Int(piece) else {
                return nil
            }
            numbers.append(number)
        }
        return numbers.isEmpty ? nil : numbers
    }

    /// 兩個版本號誰大。比不了回 nil。
    static func compare(_ left: String, _ right: String) -> ComparisonResult? {
        guard let leftParts = parts(left), let rightParts = parts(right) else {
            return nil
        }
        for index in 0..<max(leftParts.count, rightParts.count) {
            let leftNumber = index < leftParts.count ? leftParts[index] : 0
            let rightNumber = index < rightParts.count ? rightParts[index] : 0
            if leftNumber != rightNumber {
                return leftNumber < rightNumber ? .orderedAscending : .orderedDescending
            }
        }
        return .orderedSame
    }

    /// candidate 是不是比 current 新。比不了一律當作不是，不提示。
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        compare(candidate, current) == .orderedDescending
    }

    /// 比這個版本高一版的版本號（最後一段加一），測試開關「模擬有新版本」用。比不了回 nil。
    static func next(after version: String) -> String? {
        guard var numbers = parts(version), let last = numbers.last, last < Int.max else {
            return nil
        }
        numbers[numbers.count - 1] = last + 1
        return numbers.map(String.init).joined(separator: ".")
    }
}
