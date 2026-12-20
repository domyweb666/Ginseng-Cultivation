import Foundation
import Observation
import RencanCore
import SwiftUI

/// 爬塔的存檔出了什麼事。入口卡照實寫出來，不默默當作沒事。
enum TowerStorageIssue: Equatable {
    /// 存下來的進度讀不出來。壞的那一份先不動，等使用者自己點了才換掉。
    case unreadable
    /// 這一次沒存進去。
    case unwritable
}

/// 妖怪廚房（放置爬塔，2026-12-20）這邊 app 自己要記的事：爬塔進度、帶哪四招、還沒看的閉關成果。
/// 怎麼打、打多快、換不換得到擺設都是 RencanCore 算的（TowerEngine、TowerReporter），這裡只負責
/// 把結果存起來。入口卡、爬塔主畫面、配招式、洞府、閉關歸來看同一份，所以是從 environment 注入的服務。
/// 只在 UserDefaults 存三份 JSON，不動 SwiftData 模型，資料庫不用遷移。
/// 攻擊只來自修為（TowerPower 從 Digest 算），這裡沒有任何一條路會改到修煉紀錄。
@MainActor
@Observable
final class TowerCenter {
    private(set) var progress: TowerProgress
    private(set) var loadout: TowerLoadout
    /// 上次看過「閉關歸來」之後累積的成果。
    private(set) var pendingRun: TowerRun
    private(set) var issue: TowerStorageIssue?
    /// nil 是只記在記憶體（跟 AchievementCenter 一樣）。
    private let defaults: UserDefaults?

    /// 遊戲層開關存在 UserDefaults 的哪個鍵（設定頁「一般」區的「妖怪廚房」，預設開）。
    static let enabledKey = "tower.enabled"
    static let progressKey = "tower.progress"
    static let loadoutKey = "tower.loadout"
    static let pendingRunKey = "tower.pendingRun"

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        var stored = TowerStored()
        var isBroken = false
        do {
            stored = try TowerStored(reading: defaults)
        } catch {
            isBroken = true
        }
        progress = stored.progress
        loadout = stored.loadout
        pendingRun = stored.pendingRun
        issue = isBroken ? .unreadable : nil
    }

    /// 有一段夠久的閉關成果還沒看。
    var hasReturnReport: Bool {
        !pendingRun.isEmpty && pendingRun.awaySeconds >= TowerTables.returnReportMinimumSeconds
    }

    /// 把上次結算到現在這段時間打完。isWatching 是爬塔主畫面開著、使用者正看著打：
    /// 這種成果不算進「閉關歸來」，不然盯著看半小時，下次打開會跳一張自己剛看過的報告。
    func settle(digest: Digest, now: Date, isWatching: Bool = false) {
        let power = TowerPower(digest: digest, loadout: loadout)
        let settlement = TowerEngine.settle(
            progress, power: power, now: now.timeIntervalSince1970
        )
        progress = settlement.progress
        if !isWatching {
            pendingRun = pendingRun.merged(with: settlement.run)
        }
        save(isUserAction: false)
    }

    /// 遊戲層關掉的那段時間不算：重新打開時從現在起算。
    func restartClock(now: Date) {
        progress.lastSettledAt = now.timeIntervalSince1970
        save(isUserAction: false)
    }

    /// 「閉關歸來」看過了。
    func collectReturn() {
        pendingRun = TowerRun()
        save(isUserAction: true)
    }

    /// 這一排改帶這一招。
    func choose(move: Move) {
        loadout.choose(move)
        save(isUserAction: true)
    }

    /// 用靈石換一件擺設；換不換得到由 RencanCore 判。
    func buy(code: String) -> TowerPurchase {
        let purchase = TowerReporter.buy(code, progress: progress)
        if case .bought(let next) = purchase {
            progress = next
            save(isUserAction: true)
        }
        return purchase
    }

    /// 清除所有資料時一起清；進度讀不出來、使用者點了重新開始時也走這裡。
    func reset() {
        progress = TowerProgress()
        loadout = TowerLoadout()
        pendingRun = TowerRun()
        issue = nil
        defaults?.removeObject(forKey: Self.progressKey)
        defaults?.removeObject(forKey: Self.loadoutKey)
        defaults?.removeObject(forKey: Self.pendingRunKey)
    }

    /// 存檔。進度讀不出來時，自動結算不存（不蓋掉壞的那一份），使用者自己動手的才存。
    private func save(isUserAction: Bool) {
        guard isUserAction || issue != .unreadable else { return }
        guard let defaults else {
            issue = nil
            return
        }
        do {
            let encoder = JSONEncoder()
            let progressData = try encoder.encode(progress)
            let loadoutData = try encoder.encode(loadout)
            let pendingData = try encoder.encode(pendingRun)
            defaults.set(progressData, forKey: Self.progressKey)
            defaults.set(loadoutData, forKey: Self.loadoutKey)
            defaults.set(pendingData, forKey: Self.pendingRunKey)
            issue = nil
        } catch {
            issue = .unwritable
        }
    }
}

/// 存在 UserDefaults 的那三份。沒存過就是全新的；有存但解不開會丟錯，由 TowerCenter 記成讀不出來。
@MainActor
private struct TowerStored {
    var progress = TowerProgress()
    var loadout = TowerLoadout()
    var pendingRun = TowerRun()

    init() {}

    init(reading defaults: UserDefaults?) throws {
        guard let defaults else { return }
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: TowerCenter.progressKey) {
            progress = try decoder.decode(TowerProgress.self, from: data)
        }
        if let data = defaults.data(forKey: TowerCenter.loadoutKey) {
            loadout = try decoder.decode(TowerLoadout.self, from: data)
        }
        if let data = defaults.data(forKey: TowerCenter.pendingRunKey) {
            pendingRun = try decoder.decode(TowerRun.self, from: data)
        }
    }
}

/// 什麼時候該結算一次：存完一筆（修為可能變了）、回到前景、遊戲層打開。
private struct TowerSettleTrigger: Equatable {
    let revision: Int
    let isActive: Bool
    let isOn: Bool
}

/// 掛在四頁那一層：遊戲層開著、app 在前景才結算；關著就完全不動。
/// 只是把時間算掉、把進度存起來，不跳任何畫面（閉關歸來等使用者自己點開爬塔才出）。
struct TowerSettling: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(StoreService.self) private var store
    @Environment(TowerCenter.self) private var towers
    @AppStorage(TowerCenter.enabledKey) private var isTowerOn = true
    let digest: Digest

    func body(content: Content) -> some View {
        content
            .onChange(of: isTowerOn) { _, isOn in
                if isOn {
                    towers.restartClock(now: Date())
                }
            }
            .task(id: trigger) {
                let current = trigger
                guard current.isOn, current.isActive else { return }
                towers.settle(digest: digest, now: Date())
            }
    }

    private var trigger: TowerSettleTrigger {
        TowerSettleTrigger(
            revision: store.revision, isActive: scenePhase == .active, isOn: isTowerOn
        )
    }
}
