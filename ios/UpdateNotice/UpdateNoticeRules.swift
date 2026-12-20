import Foundation

/// 更新提示的三個判斷：今天要不要查、這個版本要不要提示、要不要顯示「新功能」頁。
/// 只用 Foundation、不碰存檔和網路，值都從外面傳進來，Linux 上也能跑測試（ios/Package.swift）。
enum UpdateNoticeRules {
    /// 把日期換成使用者所在時區的日曆日「2026-12-20」，用來記「今天查過了」。
    static func dayStamp(_ date: Date, calendar: Calendar) -> String {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        return [day.year, day.month, day.day].map { String($0 ?? 0) }.joined(separator: "-")
    }

    /// 今天要不要去查 App Store。開關關掉不查；同一個日曆日查過（成功或失敗都算）不再查。
    static func shouldCheck(isEnabled: Bool, today: String, lastCheckDay: String?) -> Bool {
        isEnabled && today != lastCheckDay
    }

    /// 查到的最新版本要不要跳提示。要比現在裝的新，而且這個版本還沒提示過。
    /// 提示過 1.3 之後出了 1.4，1.4 會再跳一次。
    static func shouldPrompt(latest: String, current: String, lastPrompted: String?) -> Bool {
        guard UpdateNoticeVersion.isNewer(latest, than: current) else {
            return false
        }
        guard let lastPrompted else {
            return true
        }
        return UpdateNoticeVersion.isNewer(latest, than: lastPrompted)
    }

    /// 這次啟動要顯示的「新功能」文字。回 nil 就是不顯示。
    /// - lastOpened：上次開啟時的版本。沒有紀錄的話看 isExistingUser：
    ///   已經有資料的是舊使用者（裝這個模組之前就在用），當作剛更新完；沒有資料的是全新安裝，不顯示。
    /// - notes：新功能文字，版本號對幾條短句。這一版沒寫或是空的就不顯示。
    static func whatsNew(
        current: String, lastOpened: String?, isExistingUser: Bool, notes: [String: [String]]
    ) -> [String]? {
        if let lastOpened {
            guard UpdateNoticeVersion.isNewer(current, than: lastOpened) else {
                return nil
            }
        } else if !isExistingUser {
            return nil
        }
        return self.notes(for: current, in: notes)
    }

    /// 找這一版的文字。「1.2」和「1.2.0」算同一版；空白的句子拿掉，一句都沒有就回 nil。
    static func notes(for version: String, in notes: [String: [String]]) -> [String]? {
        let match = notes.first { UpdateNoticeVersion.compare($0.key, version) == .orderedSame }
        guard let lines = match?.value else {
            return nil
        }
        let written = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return written.isEmpty ? nil : written
    }
}
