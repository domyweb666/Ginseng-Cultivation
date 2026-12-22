import Foundation

// 大招從哪裡來，2026-12-22 多米定的：記幾組就拿幾發，一發對應那一門功法，同一天最多 12 發，不過期。
// 照日期算，不記單筆：某天某門的組數減掉已經發過的，正的就補發。
// 所以改組數、刪掉重記、復原、Siri、匯入都不會重複發；刪掉不收回。

public enum TowerCharges {
    /// 照最近 7 天的紀錄補發，回傳補了幾發。today 是壞日期時什麼都不動。
    public static func collect(
        _ progress: inout TowerProgress, lifts: [LiftEntry], today: String
    ) -> Int {
        guard daysAgo(today, from: today) != nil else { return 0 }
        var next = progress.sanitized()
        next.granted = next.granted.filter { isKept($0.key, today: today) }
        let before = next.charges.count
        let byDay = Dictionary(grouping: lifts, by: \.date)
        let recent = byDay.filter { isRecent($0.key, today: today) }
        for (day, entries) in recent.sorted(by: { $0.key < $1.key }) {
            grant(&next, entries: entries, day: day)
        }
        progress = next
        return next.charges.count - before
    }

    /// 今天還能拿幾發。
    public static func roomToday(_ progress: TowerProgress, today: String) -> Int {
        room(progress.sanitized(), day: today)
    }

    /// 補一天的份，先記的那一門先拿。
    private static func grant(_ progress: inout TowerProgress, entries: [LiftEntry], day: String) {
        let ordered = entries.sorted { ($0.createdAtMs, $0.id) < ($1.createdAtMs, $1.id) }
        var sets: [MoveKey: Int] = [:]
        var order: [MoveKey] = []
        for entry in ordered {
            if sets[entry.move] == nil { order.append(entry.move) }
            // 一天最多 12 發，一筆先夾在 12 以內，離譜的組數才不會加到爆掉
            sets[entry.move, default: 0] += max(0, min(TowerTables.dailyCharges, entry.sets))
        }
        for move in order {
            let already = progress.granted[day]?[move.rawValue] ?? 0
            let extra = min((sets[move] ?? 0) - already, room(progress, day: day))
            guard extra > 0 else { continue }
            progress.granted[day, default: [:]][move.rawValue] = already + extra
            progress.charges += Array(repeating: move.rawValue, count: extra)
        }
    }

    private static func room(_ progress: TowerProgress, day: String) -> Int {
        let used = progress.granted[day]?.values.reduce(0, +) ?? 0
        return max(0, TowerTables.dailyCharges - used)
    }

    /// 最近 7 天（含今天），不看未來。
    private static func isRecent(_ day: String, today: String) -> Bool {
        guard let days = daysAgo(day, from: today) else { return false }
        return (0..<TowerTables.chargeDays).contains(days)
    }

    /// 帳本留最近 7 天。往後幾天的也先留著：飛過換日線今天會倒退一天，丟掉的話回來會再發一次。
    private static func isKept(_ day: String, today: String) -> Bool {
        guard let days = daysAgo(day, from: today) else { return false }
        return abs(days) < TowerTables.chargeDays
    }

    /// day 是 today 的幾天前；壞日期是 nil，那一天就當作沒有。園子（Garden.swift）也用這個。
    static func daysAgo(_ day: String, from today: String) -> Int? {
        do {
            return try Formulas.daysBetween(day, today)
        } catch {
            return nil
        }
    }
}
