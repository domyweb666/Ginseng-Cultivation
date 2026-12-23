import Foundation
import Observation
import RencanCore
import SwiftUI

/// 園子與關主的存檔出了什麼事。畫面照實寫出來，不默默當作沒事。
enum TowerStorageIssue: Equatable {
    /// 存下來的進度讀不出來。壞的那一份先不動，等使用者自己點了重新開始才換掉。
    case unreadable
    /// 這一次沒存進去。
    case unwritable
}

/// 關主、大招、園子（練完種下、隔天收成，2026-12-23 改版）這邊 app 自己要記的事：打到哪、還沒丟的大招、
/// 拔過哪幾隻、哪一天換了哪種土。哪天該長、長哪一種、關主怎麼打都是 RencanCore 算的
/// （GardenEngine、TowerBattle、TowerCharges），這裡只負責把結果存起來。
/// 分頁列、戰場、園子看同一份，所以是從 environment 注入的服務。
/// 只在 UserDefaults 存一份 JSON，不動 SwiftData 模型，資料庫不用遷移；沒有任何一條路會改到修煉紀錄。
@MainActor
@Observable
final class TowerCenter {
    private(set) var progress: TowerProgress
    private(set) var issue: TowerStorageIssue?
    /// 戰場正開著：大招由戰場自己補（TowerStage.update），補在別處會被它存的那一份蓋掉。
    private(set) var isWatching = false
    /// nil 是只記在記憶體（跟 AchievementCenter 一樣）。
    private let defaults: UserDefaults?

    /// 遊戲層開關存在 UserDefaults 的哪個鍵（設定頁「一般」區的「園子」，預設開）。
    /// 改版前就是這個鍵，不能換：原本關掉的人要維持關掉。
    static let enabledKey = "tower.enabled"
    static let progressKey = "tower.progress"
    /// 以前版本用過的鍵（帶哪四招、還沒看的離線成果）。不再讀寫，只在清除資料時一起刪。
    private static let oldKeys = ["tower.loadout", "tower.pendingRun"]

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        var stored = TowerProgress()
        var isBroken = false
        do {
            stored = try Self.stored(in: defaults)
        } catch {
            isBroken = true
        }
        progress = stored
        issue = isBroken ? .unreadable : nil
    }

    /// 沒存過就是全新的；有存但解不開會丟錯。
    private static func stored(in defaults: UserDefaults?) throws -> TowerProgress {
        guard let data = defaults?.data(forKey: progressKey) else { return TowerProgress() }
        return try JSONDecoder().decode(TowerProgress.self, from: data)
    }

    // MARK: 大招與戰場

    /// 照修煉紀錄補發大招，回傳多了幾發。進度讀不出來的時候不補，等使用者決定要不要重來。
    func collectCharges(digest: Digest) -> Int {
        guard issue != .unreadable else { return 0 }
        let gained = TowerCharges.collect(&progress, lifts: digest.lifts, today: digest.today)
        if gained > 0 {
            save()
        }
        return gained
    }

    /// 戰場打開：先把大招補齊，之後由戰場接手。
    func beginWatching(digest: Digest) {
        _ = collectCharges(digest: digest)
        isWatching = true
    }

    /// 戰場把打到哪交回來存（離開、進背景、每丟一發大招）。
    func keep(_ latest: TowerProgress) {
        progress = latest
        save()
    }

    /// 戰場收起來或進背景：存最後一次。
    func endWatching(_ latest: TowerProgress) {
        keep(latest)
        isWatching = false
    }

    // MARK: 園子

    /// 現在土裡有哪幾塊，舊的在前。今天是哪一天、現在幾點都照手機的時區算；
    /// 日期不拿 digest.today：app 開著過午夜時，那個還停在昨天。
    func beds(digest: Digest, now: Date) -> [GardenBed] {
        guard issue != .unreadable else { return [] }
        return GardenEngine.beds(
            progress, lifts: digest.lifts, measurements: digest.measurements,
            today: DayStamp.string(from: now),
            hour: UITestSupport.gardenHour ?? DayStamp.hour(of: now)
        )
    }

    /// 有可以拔的：分頁列那格掛紅點。
    func hasRipe(digest: Digest, now: Date) -> Bool {
        beds(digest: digest, now: now).contains(where: \.isRipe)
    }

    /// 拔出來立刻存檔。還不能拔、那天拔過了回 nil。
    func pick(_ bed: GardenBed) -> GardenHarvest? {
        guard issue != .unreadable else { return nil }
        guard let harvest = GardenEngine.pick(&progress, bed: bed) else { return nil }
        save()
        return harvest
    }

    func chooseSoil(day: String, soil: Int) {
        guard issue != .unreadable else { return }
        GardenEngine.chooseSoil(&progress, day: day, soil: soil)
        save()
    }

    // MARK: 存檔

    /// 清除所有資料時一起清；進度讀不出來、使用者點了重新開始時也走這裡。
    func reset() {
        progress = TowerProgress()
        issue = nil
        for key in [Self.progressKey] + Self.oldKeys {
            defaults?.removeObject(forKey: key)
        }
    }

    /// 進度讀不出來時一律不存，壞的那一份只有 reset 能換掉。
    private func save() {
        guard issue != .unreadable else { return }
        do {
            let data = try JSONEncoder().encode(progress)
            defaults?.set(data, forKey: Self.progressKey)
            issue = nil
        } catch {
            issue = .unwritable
        }
    }
}

/// 什麼時候重看一次：存完一筆、回到前景、遊戲層打開、拔了一隻、清掉重來。
private struct GardenCheckTrigger: Equatable {
    let revision: Int
    let isActive: Bool
    let isOn: Bool
    let pickedCount: Int
    let isReadable: Bool
}

/// 掛在三頁那一層：遊戲層開著、app 在前景時，照修煉紀錄補發大招，再看有沒有可以拔的（分頁列的紅點）。
/// app 一直開著也會在早上該熟的那一刻再看一次。遊戲層關著就完全不動。
struct GardenWatching: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(StoreService.self) private var store
    @Environment(TowerCenter.self) private var towers
    @AppStorage(TowerCenter.enabledKey) private var isTowerOn = true
    let digest: Digest
    @Binding var hasRipe: Bool

    /// 找不到下一個整點時（日曆壞了）多久再看一次；醒來多等一下，才確定已經過了那個整點
    private static let fallbackSeconds: Double = 3600
    private static let marginSeconds: Double = 1

    func body(content: Content) -> some View {
        content.task(id: trigger) {
            await watch()
        }
    }

    private func watch() async {
        guard isTowerOn, scenePhase == .active else { return }
        if !towers.isWatching {
            _ = towers.collectCharges(digest: digest)
        }
        while !Task.isCancelled {
            let now = Date()
            hasRipe = towers.hasRipe(digest: digest, now: now)
            let next = DayStamp.next(hour: GardenTables.ripeHour, after: now)
            let wait = next.map { $0.timeIntervalSince(now) } ?? Self.fallbackSeconds
            guard await Task.pause(seconds: wait + Self.marginSeconds) else { return }
        }
    }

    private var trigger: GardenCheckTrigger {
        GardenCheckTrigger(
            revision: store.revision, isActive: scenePhase == .active, isOn: isTowerOn,
            pickedCount: towers.progress.picked.count, isReadable: towers.issue != .unreadable
        )
    }
}
