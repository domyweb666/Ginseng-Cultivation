import RencanCore
import SwiftData
import SwiftUI

private enum Metrics {
    /// 空狀態那張卡離頂端多少（2026-11-18 多米看真機說太貼頂，沒有安全距離）。
    /// 有境界時最上面是分享那一列，44 高、圖示在中間，本身就離狀態列有一段，不再另外加這 16
    /// （2026-12-23：幫第一屏擠出高度，讓「今天」卡露出來）。
    static let emptyTopInset: CGFloat = 16
}

/// 什麼時候重看一次土裡有哪幾塊：存完一筆、回到前景、換回這一頁、換日、拔了一隻、清掉重來。
private struct BedCheckTrigger: Equatable {
    let revision: Int
    let isActive: Bool
    let isShown: Bool
    let today: String
    let pickedCount: Int
    let isReadable: Bool
}

/// 境界頁（分頁列最左那格；2026-12-23 多米定案介面重排，畫布在 .uiux/介面重排-2026-12-23）。
/// 由上到下：右上角的分享修煉卡、境界碑（宗門身分與這一期的進度都收在裡面）、體組成那一列、
/// 「今天」卡、週報入口卡。原本頂列的宗門那一行、本週與累計兩格天數、頁面最下面的今天的修煉清單都拿掉：
/// 天數搬去分析頁，清單改從「今天」卡第三列彈出（TodayLiftsSheet）。
/// 有任何一筆紀錄就有境界碑（2026-12-09 境界改看修為）；一筆都沒有時是空狀態那張卡，
/// 沒有體組成列與週報卡。週報卡固定留在這一頁，不再看園子開關（開關 2026-12-23 拿掉）。
/// 「記一筆修煉」是分頁列中間的加號（2026-12-15 多米定）。表單都是彈出來的，掛在 PagesView。
struct RealmView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    @Environment(TowerCenter.self) private var towers
    /// 今天記的修煉，照記的先後排。資料庫只撈今天的，不在畫面裡篩全部（2026-11-26 性能審查）。
    /// 「今天」卡要靠它算今天練了幾門。
    @Query private var todayLifts: [LiftRecord]
    /// 土裡現在有哪幾塊（還不能拔的也在裡面）。算一次要翻過全部修煉紀錄，所以不在 body 裡每次重算，
    /// bedCheck 變了才重看。app 開著放過早上 5 點不會自己更新，回到前景或換回這一頁就會；
    /// 為了這一列不另外寫一個計時。
    @State private var beds: [GardenBed] = []
    let digest: Digest
    /// 最新那筆量測是手打的還是健康 app 帶進來的。
    let latestSource: RecordSource?
    /// 健康 app 這條線現在怎麼樣（RootTabView 回到前景時去讀一次）。
    let healthStatus: HealthLinkStatus

    init(digest: Digest, latestSource: RecordSource?, healthStatus: HealthLinkStatus) {
        self.digest = digest
        self.latestSource = latestSource
        self.healthStatus = healthStatus
        // 過了午夜 digest.today 會換，RootTabView 重畫時這裡跟著換成新的一天。
        let today = digest.today
        let isToday = #Predicate<LiftRecord> { $0.day == today }
        _todayLifts = Query(filter: isToday, sort: \LiftRecord.createdAt)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: RencanLayout.groupSpacing) {
                if let realm = digest.realm {
                    shareRow
                    SteleView(realm: realm, digest: digest)
                    SourceRow(
                        measurement: digest.body?.measurement, source: latestSource,
                        today: digest.today, status: healthStatus
                    )
                } else {
                    emptyStele
                }
                todaySection
                if digest.realm != nil {
                    WeeklyEntryCard(digest: digest)
                }
            }
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.top, digest.realm == nil ? Metrics.emptyTopInset : 0)
            .padding(.bottom, RencanLayout.sectionSpacing)
        }
        .onChange(of: bedCheck, initial: true) {
            refreshBeds()
        }
    }

    /// 右上角的分享修煉卡（2026-11-19 多米選「一」）。2026-12-23 頂列的宗門那一行收進境界碑，
    /// 多米說這顆留在原位；所以這一列只剩它，靠右。還沒有境界碑時不放，這一列也不佔高度。
    private var shareRow: some View {
        HStack {
            Spacer(minLength: 0)
            ShareCardButton()
        }
        .frame(minHeight: RencanLayout.tapTarget)
    }

    /// 「今天」卡。三列都沒有就整張不放，連小標也沒有。它跟上面是不同的兩段，
    /// 所以比卡與卡之間多留一點（段落的間距）。
    @ViewBuilder private var todaySection: some View {
        let summary = todaySummary
        if !summary.isEmpty {
            TodayCard(summary: summary, progress: readableProgress)
                .padding(.top, RencanLayout.sectionSpacing - RencanLayout.groupSpacing)
        }
    }

    private var todaySummary: TodaySummary {
        TodaySummary(
            beds: beds, progress: readableProgress, lifts: todayLifts.compactMap(\.entry),
            today: digest.today
        )
    }

    /// 園子的進度讀不出來時當成全新的：可以拔的那一列 TowerCenter 本來就回空的，
    /// 大招那一列也不放，等使用者在園子決定要不要重新開始。
    private var readableProgress: TowerProgress {
        towers.issue == .unreadable ? TowerProgress() : towers.progress
    }

    private var bedCheck: BedCheckTrigger {
        BedCheckTrigger(
            revision: store.revision, isActive: scenePhase == .active,
            isShown: flow.page == .realm, today: digest.today,
            pickedCount: towers.progress.picked.count, isReadable: towers.issue != .unreadable
        )
    }

    /// 今天是哪一天、現在幾點由 TowerCenter 照手機的時鐘算。
    private func refreshBeds() {
        let latest = towers.beds(digest: digest, now: Date())
        if latest != beds {
            beds = latest
        }
    }

    /// 一筆紀錄都沒有：築基那張立繪、一句說明、手動輸入的入口。健康 app 讀不到時照畫布 RealmEmpty
    /// 多一顆「去設定打開讀取」。這時沒有境界碑，讀屏把「還沒開始修煉」當這一頁的標題。
    private var emptyStele: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            Image(RencanPortrait.name(realmIndex: nil))
                .resizable()
                .scaledToFill()
                .frame(
                    width: RencanLayout.portraitSize.width,
                    height: RencanLayout.portraitSize.height
                )
                .background(Color.rencan.tint)
                .clipShape(RoundedRectangle(cornerRadius: RencanLayout.portraitCornerRadius))
                .accessibilityLabel("人蔘精立繪")
            Text("還沒開始修煉")
                .font(RencanType.title3)
                .accessibilityAddTraits(.isHeader)
            Text(HealthLinkText.emptyHint(for: healthStatus))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("realm-empty-hint")
            Button("手動輸入體組成") {
                flow.sheet = .measurementForm
            }
            .buttonStyle(RencanSecondaryButtonStyle())
            if healthStatus == .needsGuide {
                HealthGuideButton()
            }
        }
        .frame(maxWidth: .infinity)
        .rencanCard(cornerRadius: RencanLayout.heroCornerRadius)
    }
}
