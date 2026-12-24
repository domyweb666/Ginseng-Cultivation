import RencanCore
import SwiftUI

/// 什麼時候該看一次有沒有新拿到的成就：存完一筆（存檔次數變了）、回到前景、全螢幕慶祝收掉。
/// 慶祝或戰場還蓋著就先不看，等它收掉這個值變了再看，橫幅才不會疊在慶祝上面、或被戰場蓋掉。
struct AchievementCheckTrigger: Equatable {
    let revision: Int
    let isActive: Bool
    let isCovered: Bool
}

/// 境界、分析、設定三頁可以左右滑，也可以點底部的分頁列，預設停在最左邊的境界；園子只能從分頁列進出。
/// 2026-11-16 多米要原生分頁列，那時左右滑被拿掉；2026-11-18 他又要能滑。系統分頁列跟左右滑不能並存，
/// 所以改回翻頁式的 TabView，分頁列自己畫（RencanTabBar），樣子照原生的浮動膠囊，
/// 代價是沒有 iOS 26 的液態玻璃折射，改用系統的半透明材質。
/// 表單、慶祝、戰場掛在這一層，四頁共用；小提示與復原掛在目前那一頁上，才不會蓋住分頁列。
struct PagesView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    @Environment(TowerCenter.self) private var towers
    /// 土裡有可以拔的，園子那格掛紅點（GardenWatching 算）。
    @State private var hasRipe = false
    /// 園子的進度讀不出來，正在問要不要重新開始（TowerCover）。
    @State private var isAskingReset = false
    /// 翻頁的 TabView 停在哪一頁。它只有境界、分析、設定三頁，園子疊在上面時就停在進園子前那一頁。
    @State private var swipePage = RencanPage.realm
    let digest: Digest
    let lifts: [LiftRecord]
    let latestSource: RecordSource?
    let healthStatus: HealthLinkStatus

    var body: some View {
        @Bindable var flow = flow
        // 分頁列要沉進底部 Home 條的區域一點才像原生的位置，沉多少得看這支手機底部留多少，
        // 所以在這裡量一次，分頁列的位置跟每頁要讓出的高度都從同一個數字算。
        // 狀態列多高也在這裡量：三頁伸到狀態列底下之後，頁裡面量到的不一定是它。
        GeometryReader { proxy in
            pages(
                safeAreaTop: proxy.safeAreaInsets.top, safeAreaBottom: proxy.safeAreaInsets.bottom
            )
        }
        // UI 測試看小螢幕：四頁連分頁列一起框小，框裡量到的安全區是 0，等於沒有 Home 條的手機
        .modifier(TowerTestFrame())
        .ignoresSafeArea(.keyboard)
        .sheet(
            item: $flow.sheet, onDismiss: { flow.returnToTowerIfNeeded() },
            content: { sheetContent($0).presentationDragIndicator(.visible) }
        )
        .modifier(TowerCover(digest: digest, isAskingReset: $isAskingReset))
        .overlay {
            if let celebration = flow.celebration {
                CelebrationView(celebration: celebration)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: RencanLayout.fadeSeconds), value: flow.celebration)
        .onChange(of: flow.celebration) {
            flow.returnToTowerIfNeeded()
        }
        // 拿到新成就的橫幅掛在四頁上面、慶祝下面（慶祝開著時本來就不出）。
        .overlay(alignment: .top) {
            AchievementBanner()
        }
        .task(id: achievementCheck) {
            checkAchievements()
        }
        .modifier(GardenWatching(digest: digest, hasRipe: $hasRipe))
        .onChange(of: flow.page, initial: true) { old, new in
            pageChanged(from: old, to: new)
        }
    }

    private var achievementCheck: AchievementCheckTrigger {
        AchievementCheckTrigger(
            revision: store.revision, isActive: scenePhase == .active,
            isCovered: flow.celebration != nil || flow.isTowerShowing
        )
    }

    /// 比對這次拿到的與以前出過橫幅的，新的才出橫幅（AchievementCenter.announce）。
    private func checkAchievements() {
        let check = achievementCheck
        guard check.isActive, !check.isCovered else { return }
        do {
            let report = try achievements.report(for: digest, revision: check.revision)
            achievements.announce(report)
        } catch {
            flow.showError(error)
        }
    }

    /// 點了分頁列的一格。已經在分析頁再點一次「分析」，是從第二層回第一層。
    private func select(_ target: RencanPage) {
        if target == .garden {
            openGarden()
        } else if target == .analysis, flow.page == .analysis {
            flow.analysisDetail = nil
        } else {
            flow.page = target
        }
    }

    /// 分頁列的「園子」。進度讀不出來時先問過，使用者答應了才把壞的那一份換掉。
    private func openGarden() {
        if towers.issue == .unreadable {
            isAskingReset = true
        } else if UITestSupport.startsInFight {
            flow.openFight()
        } else {
            flow.openGarden()
        }
    }

    /// 換頁之後：記住翻頁的 TabView 該停在哪。不從分頁列進園子的路（境界頁「今天」卡、戰場按去睡覺）
    /// 也會走到這裡，進度讀不出來時一樣退回原本那一頁、先問過。
    private func pageChanged(from old: RencanPage, to new: RencanPage) {
        guard new == .garden else {
            swipePage = new
            return
        }
        guard towers.issue == .unreadable else { return }
        flow.page = old == .garden ? swipePage : old
        isAskingReset = true
    }

    /// 翻頁 TabView 的選中頁。園子開著時交出進園子前那一頁，TabView 才不會拿到它沒有的園子；
    /// 這時底下三頁點不到，TabView 自己寫回來的值也不收，免得把人帶離園子。
    private var swipeSelection: Binding<RencanPage> {
        let flow = flow
        let resting = swipePage
        return Binding(
            get: { flow.page == .garden ? resting : flow.page },
            set: { page in
                guard flow.page != .garden else { return }
                flow.page = page
            }
        )
    }

    /// 三頁翻頁、疊在上面的園子、再上面浮著的分頁列。分頁列中間的加號開記一筆修煉，哪一頁都按得到。
    /// 三頁那一層伸到狀態列底下（2026-12-24 境界頁的立繪要貼到螢幕頂），每一頁再各自讓出狀態列；
    /// 只有境界頁有立繪時不讓。園子與分頁列掛在外面，照舊排在狀態列下面。
    private func pages(safeAreaTop: CGFloat, safeAreaBottom: CGFloat) -> some View {
        let clearance = RencanTabBar.clearance(safeAreaBottom: safeAreaBottom)
        let isGarden = flow.page == .garden
        let realmTop = digest.realm == nil ? safeAreaTop : 0
        return TabView(selection: swipeSelection) {
            RealmView(
                digest: digest, latestSource: latestSource, healthStatus: healthStatus,
                statusBarHeight: safeAreaTop
            )
            .tabPage(.realm, current: flow.page, clearance: clearance, topInset: realmTop)
            .tag(RencanPage.realm)
            AnalysisView(digest: digest)
                .tabPage(.analysis, current: flow.page, clearance: clearance, topInset: safeAreaTop)
                .tag(RencanPage.analysis)
            SettingsView(digest: digest)
                .tabPage(.settings, current: flow.page, clearance: clearance, topInset: safeAreaTop)
                .tag(RencanPage.settings)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea(edges: .top)
        // 園子蓋著時底下三頁點不到，旁白也不唸
        .allowsHitTesting(!isGarden)
        .accessibilityHidden(isGarden)
        .overlay {
            if isGarden {
                garden
            }
        }
        .overlay(alignment: .bottom) {
            RencanTabBar(
                page: flow.page, hasRipe: hasRipe, hasNewAchievement: hasNewAchievement,
                onLog: { flow.sheet = .liftForm }, onSelect: { select($0) }
            )
            .offset(y: RencanTabBar.sink(safeAreaBottom: safeAreaBottom))
        }
    }

    /// 園子那一頁。這一頁開著時三頁上的小提示不在，所以這裡自己放一份、倒數也歸它；
    /// 放在上面，才不會壓到底下的「打關主」。
    private var garden: some View {
        GardenView(digest: digest)
            .overlay(alignment: .top) {
                FlowBanners(isOnTop: true)
            }
    }

    /// 有拿到還沒點開看過的成就：分析那格掛小紅點（成就在分析頁的第四張卡）。
    private var hasNewAchievement: Bool {
        do {
            let report = try achievements.report(for: digest, revision: store.revision)
            return achievements.hasNew(in: report)
        } catch {
            // 算不出來的錯誤由成就那張卡照實顯示，這裡只是不掛紅點。
            return false
        }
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
        case .weekly:
            WeeklyReportView(digest: digest)
        case .today:
            TodayLiftsSheet(digest: digest)
        }
    }
}

extension View {
    /// 翻頁裡的一頁：自己鋪暖米白底，底部讓出分頁列的高度（內容還是捲得到分頁列後面）。
    /// 小提示與復原列只掛在目前那一頁，同一時間只有一份（兩份會各自倒數）；
    /// 目前是園子時三頁都不掛，園子自己有一份（PagesView.garden）。
    /// topInset 是這一頁從螢幕頂往下讓出多少：三頁那一層伸到狀態列底下，要從狀態列下面開始的頁
    /// 給狀態列的高度，內容捲上去照舊在那裡被切掉（clipped）；要貼到螢幕頂的給 0。
    /// 最後那個 ignoresSafeArea 把頁裡面自己量到的狀態列高度歸零，才不會讓兩次。
    func tabPage(
        _ page: RencanPage, current: RencanPage, clearance: CGFloat, topInset: CGFloat
    ) -> some View {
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
            .clipped()
            .padding(.top, topInset)
            .ignoresSafeArea(edges: .top)
    }
}
