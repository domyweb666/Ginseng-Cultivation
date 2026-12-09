import Foundation
import RencanCore
import SwiftData

/// 設定，整個 app 只有一筆，存在本機。
/// 身高與性別沒填就是 nil：沒有預設值，沒填就停在第一次打開那一頁（.vibe/女性版規則.md）。
@Model
final class UserSettings {
    var heightCm: Double?
    /// 「male」或「female」。
    var sexCode: String?
    /// 手打的量測要不要寫回健康 app。預設關，打開那一刻才問寫入授權。
    var healthWriteEnabled: Bool = false
    /// 使用者有沒有在設定裡把「讀取體重與體脂」關掉。系統授權在健康 app 管，這是 app 自己的開關。
    var healthReadEnabled: Bool = true
    /// 每月量測提醒有沒有開。預設關，打開那一刻才問通知權限。
    var reminderEnabled: Bool = false
    /// 每月幾號提醒（1 到 28）。
    var reminderDay: Int = Reminder.defaultDay
    /// 已經沒人讀寫：以前存付費立繪造型選哪一種，2026-12-09 付費造型整套拿掉。
    /// 欄位留著不刪，因為拿掉 SwiftData 的欄位，已裝過測試版的手機打開時資料庫可能轉不過去、整個打不開。
    var portraitStyleCode: String = "original"
    /// 修煉卡上的道號（2026-11-19 加）。選填，空字串就是沒填；舊資料沒有這欄，SwiftData 自動補空字串。
    var daoName: String = ""

    init() {}

    var sex: Sex? {
        get { sexCode.flatMap(Sex.init(rawValue:)) }
        set { sexCode = newValue?.rawValue }
    }

    /// 身高與性別都有了，才算得出境界。
    var isProfileComplete: Bool {
        heightCm != nil && sex != nil
    }
}
