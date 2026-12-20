import SwiftUI

/// 存在 UserDefaults 的四個值。key 前面加 app 自己的前綴。
struct UpdateNoticeRecords {
    let defaults: UserDefaults
    let keyPrefix: String

    /// 設定頁「產品更新」開關的 key，設定頁用 @AppStorage 讀寫。沒存過當作開。
    static func enabledKey(keyPrefix: String) -> String {
        keyPrefix + ".enabled"
    }

    private var lastCheckDayKey: String { keyPrefix + ".lastCheckDay" }
    private var promptedVersionKey: String { keyPrefix + ".promptedVersion" }
    private var lastOpenedVersionKey: String { keyPrefix + ".lastOpenedVersion" }

    var isEnabled: Bool {
        let key = UpdateNoticeRecords.enabledKey(keyPrefix: keyPrefix)
        guard defaults.object(forKey: key) != nil else {
            return true
        }
        return defaults.bool(forKey: key)
    }

    /// 上次去查的那一天（成功或失敗都記）
    var lastCheckDay: String? {
        get { defaults.string(forKey: lastCheckDayKey) }
        nonmutating set { defaults.set(newValue, forKey: lastCheckDayKey) }
    }

    /// 已經提示過的最新版本號
    var promptedVersion: String? {
        get { defaults.string(forKey: promptedVersionKey) }
        nonmutating set { defaults.set(newValue, forKey: promptedVersionKey) }
    }

    /// 上次開啟時的版本
    var lastOpenedVersion: String? {
        get { defaults.string(forKey: lastOpenedVersionKey) }
        nonmutating set { defaults.set(newValue, forKey: lastOpenedVersionKey) }
    }

    /// 三筆紀錄清掉（開關不動），測試開關用。
    func clear() {
        defaults.removeObject(forKey: lastCheckDayKey)
        defaults.removeObject(forKey: promptedVersionKey)
        defaults.removeObject(forKey: lastOpenedVersionKey)
    }
}

/// 更新提示的狀態：現在要不要顯示「有新版本」、要不要顯示「新功能」。
/// app 啟動時呼叫一次 start(isExistingUser:)，畫面用 UpdateNoticeOverlay 掛在最外層。
@MainActor
@Observable
final class UpdateNoticeCenter {
    let config: UpdateNoticeConfig
    private let records: UpdateNoticeRecords
    /// 要顯示的「有新版本」提示；nil 是沒有
    private(set) var release: UpdateNoticeRelease?
    /// 要顯示的「新功能」文字；nil 是沒有
    private(set) var whatsNew: [String]?
    /// 這次開 app 已經跑過 start 了沒。回到前景不重跑
    private var hasStarted = false

    init(config: UpdateNoticeConfig, defaults: UserDefaults) {
        self.config = config
        records = UpdateNoticeRecords(defaults: defaults, keyPrefix: config.keyPrefix)
    }

    /// 啟動時呼叫一次：先看要不要顯示「新功能」，再到背景問 App Store 有沒有新版本。
    /// isExistingUser：這支手機上已經有這款 app 的資料了沒（分辨全新安裝與舊使用者）。
    func start(isExistingUser: Bool) async {
        guard !hasStarted else {
            return
        }
        hasStarted = true
        resolveWhatsNew(isExistingUser: isExistingUser)
        await checkStore()
    }

    /// 「新功能」只算一次：算完就把現在的版本記成「上次開啟時的版本」，下次啟動不再顯示。
    private func resolveWhatsNew(isExistingUser: Bool) {
        let current = config.currentVersion
        whatsNew = UpdateNoticeRules.whatsNew(
            current: current, lastOpened: records.lastOpenedVersion,
            isExistingUser: isExistingUser, notes: config.whatsNew
        )
        // 版本號讀不到（空字串）就不記，免得之後永遠比不了
        if UpdateNoticeVersion.parts(current) != nil {
            records.lastOpenedVersion = current
        }
    }

    /// 每天最多查一次；開關關掉完全不連網。查到新版本、而且這一版還沒提示過才顯示。
    private func checkStore() async {
        let today = UpdateNoticeRules.dayStamp(Date(), calendar: .current)
        let shouldCheck = UpdateNoticeRules.shouldCheck(
            isEnabled: records.isEnabled, today: today, lastCheckDay: records.lastCheckDay
        )
        guard shouldCheck else {
            return
        }
        // 先記再查：查失敗也算今天查過，不會每次打開都重試
        records.lastCheckDay = today
        let found = await UpdateNoticeFetch.latestRelease(
            bundleId: config.bundleId, country: config.country
        )
        guard let found else {
            return
        }
        // 等回應的時候使用者可能剛好把開關關了
        guard records.isEnabled else {
            return
        }
        let shouldPrompt = UpdateNoticeRules.shouldPrompt(
            latest: found.version, current: config.currentVersion,
            lastPrompted: records.promptedVersion
        )
        guard shouldPrompt else {
            return
        }
        // 一顯示就記：看過就算，不管按更新還是關掉，這一版都不再跳
        records.promptedVersion = found.version
        release = found
    }

    /// 關掉「有新版本」提示（按之後再說、右上角關閉、或按了前往 App Store）。
    func closePrompt() {
        release = nil
    }

    /// 關掉「新功能」頁。
    func closeWhatsNew() {
        whatsNew = nil
    }

    // MARK: 測試開關（UpdateNoticeDebugSection 用）

    /// 假裝 App Store 上有比現在高一版的版本，不管今天查過沒、這一版提示過沒，馬上顯示。
    /// storeURL 是按「前往 App Store」要開的頁面。
    func simulateUpdate(storeURL: URL) {
        let version = UpdateNoticeVersion.next(after: config.currentVersion) ?? config.currentVersion
        whatsNew = nil
        release = UpdateNoticeRelease(version: version, storeURL: storeURL)
    }

    /// 假裝剛從上一版更新上來，馬上顯示「新功能」頁。這一版還沒寫文字就用示範句。
    func simulateWhatsNew() {
        release = nil
        let written = UpdateNoticeRules.notes(for: config.currentVersion, in: config.whatsNew)
        whatsNew = written ?? UpdateNoticeText.sampleNotes
    }

    /// 清掉「今天查過了」「這一版提示過了」「上次開啟的版本」三筆紀錄。
    func clearRecords() {
        records.clear()
        release = nil
        whatsNew = nil
        hasStarted = false
    }
}
