import RencanCore
import SwiftData
import SwiftUI

/// 四頁哪一頁。順序就是底部分頁列由左到右：境界、分析、週報、設定，記一筆的加號夾在分析與週報中間
/// （2026-12-15 多米定：左兩格、右兩格；同一天成就那格換成週報，成就回到設定頁最上面的入口卡）。
/// 深連結（通知、小工具、Siri）只准帶境界、分析、設定這三個值（標準清單 I2）。
enum RencanPage: Int, CaseIterable {
    case realm
    case analysis
    case weekly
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

/// 什麼時候該看一次有沒有新拿到的成就：存完一筆（存檔次數變了）、回到前景、全螢幕慶祝收掉。
/// 慶祝還開著就先不看，等它收掉這個值變了再看，橫幅才不會疊在慶祝上面。
struct AchievementCheckTrigger: Equatable {
    let revision: Int
    let isActive: Bool
    let isCelebrating: Bool
}

/// 最外層：讀資料、拿畫面摘要、決定顯示第一次打開那頁還是四頁。
/// 量測、修煉、設定在這裡用 @Query 讀一次；Digest 從 StoreService 的快取拿（資料沒變不重算），
/// 往下傳一份，四頁拿到的是同一份數字。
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
                    flow.showToast("從健康 app 帶入 \(added) 筆量測")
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

/// 看過的最新週報存在 UserDefaults 的哪個鍵。
private enum WeeklySeen {
    static let key = "weeklyReportSeenWeekStart"
}

/// 四頁可以左右滑，也可以點底部的分頁列，預設停在最左邊的境界。
/// 2026-11-16 多米要原生分頁列，那時左右滑被拿掉；2026-11-18 他又要能滑。系統分頁列跟左右滑不能並存，
/// 所以改回翻頁式的 TabView，分頁列自己畫（RencanTabBar），樣子照原生的浮動膠囊，
/// 代價是沒有 iOS 26 的液態玻璃折射，改用系統的半透明材質。
/// 表單、慶祝掛在這一層，四頁共用；小提示與復原掛在目前那一頁上，才不會蓋住分頁列。
struct PagesView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    /// 看過的最新一份週報是哪一週（那週週一）。新的一週出來、還沒點進週報那頁，週報那格掛小紅點。
    /// 只存一個日期字串，不動 SwiftData 模型（跟 AchievementCenter 存看過的成就同一個做法）。
    @AppStorage(WeeklySeen.key) private var weeklySeenStart = ""
    let digest: Digest
    let lifts: [LiftRecord]
    let latestSource: RecordSource?
    let healthStatus: HealthLinkStatus

    var body: some View {
        @Bindable var flow = flow
        // 分頁列要沉進底部 Home 條的區域一點才像原生的位置，沉多少得看這支手機底部留多少，
        // 所以在這裡量一次，分頁列的位置跟每頁要讓出的高度都從同一個數字算。
        GeometryReader { proxy in
            pages(safeAreaBottom: proxy.safeAreaInsets.bottom)
        }
        .ignoresSafeArea(.keyboard)
        .sheet(item: $flow.sheet) { sheet in
            sheetContent(sheet)
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(
            isPresented: $flow.isTowerOpen, onDismiss: { flow.towerDidClose() },
            content: { TowerView(digest: digest) }
        )
        .overlay {
            if let celebration = flow.celebration {
                CelebrationView(celebration: celebration)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: RencanLayout.fadeSeconds), value: flow.celebration)
        // 拿到新成就的橫幅掛在四頁上面、慶祝下面（慶祝開著時本來就不出）。
        .overlay(alignment: .top) {
            AchievementBanner()
        }
        .task(id: achievementCheck) {
            checkAchievements()
        }
        .modifier(TowerSettling(digest: digest))
    }

    private var achievementCheck: AchievementCheckTrigger {
        AchievementCheckTrigger(
            revision: store.revision, isActive: scenePhase == .active,
            isCelebrating: flow.celebration != nil
        )
    }

    /// 比對這次拿到的與以前出過橫幅的，新的才出橫幅（AchievementCenter.announce）。
    private func checkAchievements() {
        let check = achievementCheck
        guard check.isActive, !check.isCelebrating else { return }
        do {
            let report = try achievements.report(for: digest, revision: check.revision)
            achievements.announce(report)
        } catch {
            flow.showError(error)
        }
    }

    /// 四頁翻頁加浮在上面的分頁列。分頁列中間的加號開記一筆修煉，哪一頁都按得到。
    private func pages(safeAreaBottom: CGFloat) -> some View {
        @Bindable var flow = flow
        let clearance = RencanTabBar.clearance(safeAreaBottom: safeAreaBottom)
        let weeklyStart = latestWeeklyStart
        return TabView(selection: $flow.page) {
            RealmView(digest: digest, latestSource: latestSource, healthStatus: healthStatus)
                .tabPage(.realm, current: flow.page, clearance: clearance)
                .tag(RencanPage.realm)
            AnalysisView(digest: digest)
                .tabPage(.analysis, current: flow.page, clearance: clearance)
                .tag(RencanPage.analysis)
            WeeklyReportView(digest: digest)
                .tabPage(.weekly, current: flow.page, clearance: clearance)
                .tag(RencanPage.weekly)
            SettingsView(digest: digest)
                .tabPage(.settings, current: flow.page, clearance: clearance)
                .tag(RencanPage.settings)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .overlay(alignment: .bottom) {
            RencanTabBar(
                page: $flow.page, hasNewAchievement: hasNewAchievement,
                hasNewWeekly: hasNewWeekly(weeklyStart),
                onLog: { flow.sheet = .liftForm }
            )
            .offset(y: RencanTabBar.sink(safeAreaBottom: safeAreaBottom))
        }
        .onChange(of: flow.page) { _, page in
            markWeeklySeen(on: page, weekStart: weeklyStart)
        }
        .onChange(of: weeklyStart) { _, start in
            markWeeklySeen(on: flow.page, weekStart: start)
        }
    }

    /// 有拿到還沒點開看過的成就：設定那格掛小紅點（成就的入口卡在設定頁最上面）。
    private var hasNewAchievement: Bool {
        do {
            let report = try achievements.report(for: digest, revision: store.revision)
            return achievements.hasNew(in: report)
        } catch {
            // 算不出來的錯誤由設定頁的入口卡照實顯示，這裡只是不掛紅點。
            return false
        }
    }

    /// 最新一份週報是哪一週（週一）；新手還沒有週報是 nil。
    private var latestWeeklyStart: String? {
        do {
            let report = try WeeklyReporter.report(
                lifts: digest.lifts, measurements: digest.measurements, today: digest.today
            )
            return report?.weekStart
        } catch {
            // 算不出來的錯誤由週報那頁照實顯示，這裡只是不掛紅點。
            return nil
        }
    }

    /// 有一份還沒看過的週報，而且現在不在週報那頁。
    private func hasNewWeekly(_ weekStart: String?) -> Bool {
        guard let weekStart, flow.page != .weekly else { return false }
        return weekStart != weeklySeenStart
    }

    /// 停在週報那頁就算看過這一週的。
    private func markWeeklySeen(on page: RencanPage, weekStart: String?) {
        guard page == .weekly, let weekStart else { return }
        weeklySeenStart = weekStart
    }

    @ViewBuilder
    private func sheetContent(_ sheet: AppFlow.Sheet) -> some View {
        switch sheet {
        case .liftForm:
            LiftFormView(digest: digest, lifts: lifts)
        case .measurementForm:
            MeasurementFormView(digest: digest)
        case .editLift(let record):
            EditRecordView(record: record, digest: digest)
        case .moveDetail(let key):
            MoveDetailView(key: key, digest: digest)
        case .shareCard:
            ShareCardSheet(digest: digest)
        case .achievements:
            AchievementsView(digest: digest)
        case .achievement(let code):
            AchievementDetailView(code: code, digest: digest)
        }
    }
}

extension View {
    /// 翻頁裡的一頁：自己鋪暖米白底，底部讓出分頁列的高度（內容還是捲得到分頁列後面）。
    /// 小提示與復原列只掛在目前那一頁，同一時間只有一份（兩份會各自倒數）。
    func tabPage(_ page: RencanPage, current: RencanPage, clearance: CGFloat) -> some View {
        background(Color.rencan.canvas.ignoresSafeArea())
            .overlay(alignment: .bottom) {
                if page == current {
                    FlowBanners()
                        .padding(.bottom, RencanLayout.itemSpacing)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear.frame(height: clearance)
            }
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
