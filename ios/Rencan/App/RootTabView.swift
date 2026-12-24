import RencanCore
import SwiftData
import SwiftUI

/// 哪一頁：境界、園子、分析、設定，照底部分頁列由左到右的順序（2026-12-23 介面重排；中間還有一顆加號，
/// 點了是記一筆，不是換頁）。左右滑只在境界、分析、設定之間；園子疊在它們上面，要點分頁列才進出，
/// 因為拔小人蔘是往上拉，跟左右滑放在一起會互相誤觸。
/// 深連結（通知、小工具、Siri）只准帶境界、分析、設定這三個值（標準清單 I2）。
enum RencanPage: Int, CaseIterable {
    case realm
    case garden
    case analysis
    case settings
}

/// 健康 app 這條線現在怎麼樣。境界頁的來源列與空狀態照這個決定顯示什麼（片 E2）。
enum HealthLinkStatus: Equatable {
    /// 正常，或還沒去讀過。裝置沒有健康 app、UI 測試模式也一直停在這裡。
    case idle
    /// 正在讀
    case reading
    /// 讀不到：設定裡把讀取關了，或授權沒給、健康 app 裡沒有體組成。來源列改成引導。
    case needsGuide
    /// 讀的時候出錯
    case failed
}

/// 什麼時候該去健康 app 看一次：回到前景、填完身高與性別、在設定打開讀取。
/// 三個值有一個變了就重看，所以同一次前景只會看一次。
struct HealthSyncTrigger: Equatable {
    let isActive: Bool
    let isProfileComplete: Bool
    let isReadEnabled: Bool
}

/// 最外層：讀資料、拿畫面摘要、決定顯示第一次打開那頁還是分頁那一層。
/// 量測、修煉、設定在這裡用 @Query 讀一次；Digest 從 StoreService 的快取拿（資料沒變不重算），
/// 往下傳一份，三頁拿到的是同一份數字。
struct RootTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(HealthKitService.self) private var health
    @Environment(NotificationService.self) private var notifications
    @Query(sort: \Measurement.day) private var measurements: [Measurement]
    @Query(sort: \LiftRecord.createdAt) private var lifts: [LiftRecord]
    @Query private var settingsRows: [UserSettings]
    /// 「今天」。app 回到前景時重抓，跨過午夜才不會停在昨天。
    @State private var today = DayStamp.today
    @State private var healthStatus = HealthLinkStatus.idle

    var body: some View {
        Group {
            if let settings = settingsRows.first, settings.isProfileComplete {
                switch digest() {
                case .success(let digest):
                    PagesView(
                        digest: digest, lifts: lifts, latestSource: latestSource,
                        healthStatus: healthStatus
                    )
                case .failure(let error):
                    DataErrorView(message: RencanError.message(for: error))
                }
            } else {
                FirstLaunchView()
            }
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .foregroundStyle(Color.rencan.textPrimary)
        .tint(Color.rencan.accent)
        // 回到前景：問一次支援對話有沒有新回覆（還沒送過訊息就不連網，失敗就算了）
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                today = DayStamp.today
                Task { await SupportChatSetup.refreshUnread() }
            }
        }
        // 深連結（小工具）與點通知進來：只換頁，不帶任何資料（安全標準類別 5）。
        .onOpenURL { url in
            guard let page = DeepLink.page(for: url) else { return }
            flow.page = page
        }
        // 冷啟動時 pendingPage 可能在畫面出現前就設好，onChange 會漏掉，所以用 task(id:)。
        .task(id: notifications.pendingPage) {
            guard let page = notifications.pendingPage else { return }
            notifications.pendingPage = nil
            flow.page = page
        }
        .task(id: syncTrigger) {
            await syncHealth()
        }
    }

    /// 日期最新那筆量測的來源（@Query 已照日期排好，最後一筆就是）。
    private var latestSource: RecordSource? {
        measurements.last.flatMap { RecordSource(rawValue: $0.source) }
    }

    private var syncTrigger: HealthSyncTrigger {
        let settings = settingsRows.first
        return HealthSyncTrigger(
            isActive: scenePhase == .active,
            isProfileComplete: settings?.isProfileComplete ?? false,
            isReadEnabled: settings?.healthReadEnabled ?? false
        )
    }

    /// 從健康 app 帶入「最新一筆量測那天以後」的樣本（片 E2）；一筆量測都沒有就從最早的開始拿，
    /// 換手機的人打開就重建好（PRD S21）。今天剛量的那一筆照手動結算放慶祝（settleToday），
    /// 其餘帶進來的不放慶祝，有新增才出一句小提示。
    /// 身高與性別還沒填時由第一次打開那頁自己去問健康 app，這裡不動。
    private func syncHealth() async {
        let trigger = syncTrigger
        guard trigger.isActive, trigger.isProfileComplete, health.isAvailable else { return }
        guard trigger.isReadEnabled else {
            healthStatus = .needsGuide
            return
        }
        // 原本就在引導的人不閃「讀取中」：引導那一行會跟著消失再出現，畫面跳一下。
        if healthStatus != .needsGuide {
            healthStatus = .reading
        }
        do {
            try await health.requestReadAuthorization()
            let samples = try await health.bodySamples(since: measurements.last?.day)
            let existing = measurements.map(\.entry)
            let additions = try HealthImport.merge(samples: samples, existing: existing).additions
            if try !settleToday(additions) {
                let added = try store.importHealthMeasurements(additions)
                if added > 0 {
                    flow.showToast("從健康 app 帶進來 \(added) 筆量的紀錄")
                }
            }
            let isReadable = try await isHealthReadable(hasSamples: !samples.isEmpty)
            healthStatus = isReadable ? .idle : .needsGuide
        } catch {
            // app 退到背景時這個工作會被取消，讀到一半中斷不算讀不出來。
            guard !Task.isCancelled else {
                healthStatus = .idle
                return
            }
            healthStatus = .failed
            flow.showError(error)
        }
    }

    /// 帶進來的只有一筆、而且是今天量的：照手動結算的規矩走，該放「踏入仙途」「境界突破」就放。
    /// 剛站完體脂秤打開 app 就是這個情況，這一刻是整個 app 的重點（PRD S5、S6）。
    /// 補以前的、一次帶好幾筆的不走這裡，回 false 交給整批帶入，不放慶祝。
    private func settleToday(_ additions: [MeasurementEntry]) throws -> Bool {
        guard additions.count == 1, let entry = additions.first, entry.date == today else {
            return false
        }
        guard let settings = settingsRows.first, let sex = settings.sex else { return false }
        let draft = MeasurementDraft(
            weightKg: entry.weightKg, bodyFatPercent: entry.bodyFatPercent,
            leanMassKg: entry.leanMassKg, day: entry.date, source: .health
        )
        let summary = try digest().get()
        let judgement = try store.saveMeasurement(draft, replacing: false, digest: summary)
        flow.page = .realm
        if let celebration = Celebration.make(for: judgement) {
            flow.celebration = celebration
        } else {
            flow.showToast(Celebration.toast(for: judgement, sex: sex))
        }
        return true
    }

    /// 健康 app 的體組成讀不讀得到。系統不讓 app 知道讀取授權有沒有被拒絕，只能看結果：
    /// 這次有讀到樣本、以前帶進來過、或健康 app 裡找得到一筆完整的體組成，都算讀得到。
    private func isHealthReadable(hasSamples: Bool) async throws -> Bool {
        if hasSamples { return true }
        let healthSource = RecordSource.health.rawValue
        if measurements.contains(where: { $0.source == healthSource }) { return true }
        return try await health.latestBodyComposition() != nil
    }

    /// 存檔次數、今天、身高、性別都沒變就是上次那份。body 經這裡讀到 store.revision，
    /// 存檔之後會跟著重畫；回前景這類重畫不會再整份重算。
    private func digest() -> Result<Digest, Error> {
        Result { try store.digest(today: today) }
    }
}

/// 資料算不出來時（例如某一筆日期壞了）顯示的畫面，不讓整頁空白。
struct DataErrorView: View {
    let message: String

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            Text("資料讀不出來")
                .font(RencanType.title3)
            Text(message)
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(RencanLayout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
