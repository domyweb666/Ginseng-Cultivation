import RencanCore
import SwiftData
import SwiftUI
import VeggieKit

/// app 起來要用到的東西：資料庫、改資料的服務、健康 app、通知。
@MainActor
struct AppServices {
    let container: ModelContainer
    let store: StoreService
    let health: HealthKitService
    let notifications: NotificationService

    /// 建本機資料庫（不開 iCloud，審核規範 5.1.3）。inMemory 給 UI 測試用，每次從乾淨狀態開始。
    /// app 與 Siri 要拿同一份，所以外面一律呼叫 shared()（Intents/IntentSupport.swift），不直接叫這個。
    static func make(inMemory: Bool) throws -> AppServices {
        let schema = Schema([Measurement.self, LiftRecord.self, UserSettings.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let store = StoreService(context: container.mainContext)
        // 每次存檔成功就照最新的資料重寫小工具的快照（片 G1）。摘要從 StoreService 的快取拿，
        // 跟畫面是同一份。store 擁有這個閉包，所以不強抓 store，免得互相抓住放不掉。
        let bridge = WidgetBridge()
        store.afterSave = { [unowned store] in
            bridge.publish { try store.digest(today: DayStamp.today) }
        }
        return AppServices(
            container: container, store: store, health: HealthKitService(),
            notifications: NotificationService()
        )
    }
}

/// 進入點。資料庫建不起來就顯示錯誤，不硬開一個空殼假裝正常。
@main
struct RencanApp: App {
    private let services: AppServices?
    @State private var flow = AppFlow()
    /// 成就看過了沒、出過橫幅了沒。UI 測試不寫進 UserDefaults，每次從乾淨狀態開始。
    @State private var achievements = AchievementCenter(
        defaults: UITestSupport.isUITest ? nil : .standard
    )
    /// 更新提示：App Store 有新版本的提示、更新後第一次打開的「新功能」（App/UpdateNoticeSetup.swift）
    @State private var updateNotice = UpdateNoticeSetup.makeCenter()
    /// 妖怪廚房的爬塔進度（Services/TowerCenter.swift）。UI 測試用另一份存檔，每次開 app 先清空。
    @State private var towers: TowerCenter

    init() {
        var made: AppServices?
        UITestSupport.prepareTower()
        do {
            made = try AppServices.shared()
            if let made {
                try UITestSupport.seedIfAsked(made)
                // UI 測試的示範資料有一部分直接存進資料庫、沒走 save()，記一下資料變了，
                // 第一個畫面拿到的才是塞完的那份摘要。不是 UI 測試時只是多加一，沒有影響。
                made.store.noteSavedOutsideStore()
                try UITestSupport.seedTowerIfAsked(made)
                // 在這裡就開始聽：點通知把 app 叫起來那一下，畫面還沒出現也收得到。
                made.notifications.startListening()
            }
        } catch {
            made = nil
        }
        services = made
        _towers = State(initialValue: TowerCenter(defaults: UITestSupport.towerDefaults))
    }

    var body: some Scene {
        WindowGroup {
            mainContent
        }
    }

    @ViewBuilder private var mainContent: some View {
        if let services {
            RootTabView()
                .modelContainer(services.container)
                .environment(services.store)
                .environment(services.health)
                .environment(services.notifications)
                .environment(flow)
                .environment(achievements)
                .environment(towers)
                .environment(updateNotice)
                // 蓋在整個畫面最上面的兩張卡：新功能、有新版本。平常什麼都不畫
                .modifier(UpdateNoticeOverlay(center: updateNotice, style: UpdateNoticeSetup.style))
                // 設定頁選過的外觀（淺色、深色）一打開就套上；設在視窗上，所以等畫面出來才套
                .onAppear {
                    Appearance.stored.apply()
                }
                // 打開 app 就寫一次快照：剛裝好、剛更新、跨了一天，小工具都拿得到最新的。
                // 以前在 init 裡同步算，第一個畫面要等它；改成畫面出來才寫，這時畫面已經算好摘要，
                // 快取裡就有，不用再算一次。
                // 支援對話有沒有新回覆也在這時問一次（還沒送過訊息就不連網）；回到前景時 RootTabView 再問。
                .task {
                    services.store.afterSave?()
                    await SupportChatSetup.refreshUnread()
                }
                // 更新提示另外一條，不等上面那兩件：先看要不要顯示「新功能」，再到背景問 App Store
                .task {
                    await startUpdateNotice(services)
                }
        } else {
            StartupErrorView()
        }
    }
}

extension RencanApp {
    /// UI 測試不跑：不連網，也不讓卡片蓋住要截的畫面（測試開關那支自己按按鈕叫出來）。
    /// 填過身高的人算舊使用者：裝這一版之前就在用，更新上來要看得到「新功能」；全新安裝的不顯示。
    @MainActor
    fileprivate func startUpdateNotice(_ services: AppServices) async {
        guard !UITestSupport.isUITest else { return }
        var isExistingUser = false
        do {
            isExistingUser = try services.store.digest(today: DayStamp.today).heightCm != nil
        } catch {
            // 摘要算不出來時畫面本身會顯示錯誤（RootTabView）；這裡當作新使用者，不顯示新功能
            isExistingUser = false
        }
        await updateNotice.start(isExistingUser: isExistingUser)
    }
}

/// 資料庫打不開時的畫面。
struct StartupErrorView: View {
    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            Text("資料打不開")
                .font(RencanType.title3)
            Text("請把 app 關掉再開一次。還是不行的話，手機的儲存空間可能滿了。")
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(RencanLayout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.rencan.canvas.ignoresSafeArea())
    }
}
