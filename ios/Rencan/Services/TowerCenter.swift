import Foundation
import Observation
import RencanCore
import SwiftUI

/// 妖怪廚房的存檔出了什麼事。畫面照實寫出來，不默默當作沒事。
enum TowerStorageIssue: Equatable {
    /// 存下來的進度讀不出來。壞的那一份先不動，等使用者自己點了才換掉。
    case unreadable
    /// 這一次沒存進去。
    case unwritable
}

/// 妖怪廚房（放置打怪，2026-12-22 改版）這邊 app 自己要記的事：打到哪、還沒看的離線成果、還沒丟的大招。
/// 怎麼打、打多快、換不換得到擺設都是 RencanCore 算的（TowerEngine、TowerBattle、TowerReporter），
/// 這裡只負責把結果存起來。分頁列、戰場、洞府看同一份，所以是從 environment 注入的服務。
/// 只在 UserDefaults 存兩份 JSON，不動 SwiftData 模型，資料庫不用遷移。
/// 戰力只來自修為（TowerPower 從 Digest 算），這裡沒有任何一條路會改到修煉紀錄。
@MainActor
@Observable
final class TowerCenter {
    private(set) var progress: TowerProgress
    /// 上次看過「你回來了」之後累積的成果。
    private(set) var pendingRun: TowerRun
    private(set) var issue: TowerStorageIssue?
    /// 戰場正開著：進度由戰場一拍一拍打（TowerStage），這裡先不結算，免得同一段時間算兩次。
    private(set) var isWatching = false
    /// nil 是只記在記憶體（跟 AchievementCenter 一樣）。
    private let defaults: UserDefaults?

    /// 遊戲層開關存在 UserDefaults 的哪個鍵（設定頁「一般」區的「妖怪廚房」，預設開）。
    static let enabledKey = "tower.enabled"
    static let progressKey = "tower.progress"
    /// 2026-12-20 那版存「帶哪四招」的鍵。現在自動帶等級最高的，不再讀寫，只在清除資料時一起刪。
    private static let oldLoadoutKey = "tower.loadout"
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
        pendingRun = stored.pendingRun
        issue = isBroken ? .unreadable : nil
    }

    /// 有一段夠久的離線成果還沒看。
    var hasReturnReport: Bool {
        !pendingRun.isEmpty && pendingRun.awaySeconds >= TowerTables.returnReportMinimumSeconds
    }

    /// 把上次結算到現在這段時間打完，再照修煉紀錄補發大招。戰場開著的時候什麼都不做，
    /// 那時由戰場自己補（TowerStage.update），才不會被它存的那一份蓋掉。
    func settle(digest: Digest, now: Date) {
        guard !isWatching else { return }
        let settlement = TowerEngine.settle(
            progress, power: TowerPower(digest: digest), now: now.timeIntervalSince1970
        )
        progress = settlement.progress
        pendingRun = pendingRun.merged(with: settlement.run)
        _ = collectCharges(digest: digest)
        save(isUserAction: false)
    }

    /// 剛記完一筆，照修煉紀錄補發大招，回傳多了幾發。進度讀不出來的時候不補，等使用者決定要不要重來。
    func collectCharges(digest: Digest) -> Int {
        guard issue != .unreadable else { return 0 }
        let gained = TowerCharges.collect(&progress, lifts: digest.lifts, today: digest.today)
        if gained > 0 {
            save(isUserAction: false)
        }
        return gained
    }

    /// 戰場打開：先把離開的時間打完，之後換戰場自己一拍一拍打。
    func beginWatching(digest: Digest, now: Date) {
        settle(digest: digest, now: now)
        isWatching = true
    }

    /// 戰場把打到哪交回來存（離開、進背景、每丟一發大招）。
    func keep(_ latest: TowerProgress, now: Date) {
        progress = latest
        progress.lastSettledAt = now.timeIntervalSince1970
        save(isUserAction: false)
    }

    /// 戰場收起來或進背景：存最後一次，之後的時間照離線算。
    func endWatching(_ latest: TowerProgress, now: Date) {
        keep(latest, now: now)
        isWatching = false
    }

    /// 遊戲層關掉的那段時間不算：重新打開時從現在起算。
    func restartClock(now: Date) {
        progress.lastSettledAt = now.timeIntervalSince1970
        save(isUserAction: false)
    }

    /// 「你回來了」看過了。
    func collectReturn() {
        pendingRun = TowerRun()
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
        pendingRun = TowerRun()
        issue = nil
        defaults?.removeObject(forKey: Self.progressKey)
        defaults?.removeObject(forKey: Self.oldLoadoutKey)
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
            let pendingData = try encoder.encode(pendingRun)
            defaults.set(progressData, forKey: Self.progressKey)
            defaults.set(pendingData, forKey: Self.pendingRunKey)
            issue = nil
        } catch {
            issue = .unwritable
        }
    }
}

/// 存在 UserDefaults 的那兩份。沒存過就是全新的；有存但解不開會丟錯，由 TowerCenter 記成讀不出來。
@MainActor
private struct TowerStored {
    var progress = TowerProgress()
    var pendingRun = TowerRun()

    init() {}

    init(reading defaults: UserDefaults?) throws {
        guard let defaults else { return }
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: TowerCenter.progressKey) {
            progress = try decoder.decode(TowerProgress.self, from: data)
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

/// 掛在三頁那一層：遊戲層開著、app 在前景才結算；關著就完全不動。
/// 只是把時間算掉、把進度存起來，不跳任何畫面（「你回來了」等使用者自己點開戰場才出）。戰場開著時不結算。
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
