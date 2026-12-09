import RencanCore
import SwiftData
import SwiftUI

private enum Metrics {
    /// 頂列排成一行時，宗門進度條最少要有這麼寬；放不下就把進度條換到第二行。
    static let sectBarMinimumWidth: CGFloat = 48
    /// 頂列離頂端再往下多少（2026-11-18 多米看真機說太貼頂，沒有安全距離；
    /// 2026-12-09 改版 A 拿掉「境界」兩字後，這 16 留給頂列）
    static let headerTopInset: CGFloat = 16
}

/// 境界頁（中頁，照畫布 Main 與 RealmEmpty；第一屏 2026-12-09 改成改版 A）：頂列（宗門身分與分享）、
/// 境界碑、體組成來源列、兩格天數、今天的修煉，
/// 有任何一筆紀錄就有境界碑（2026-12-09 境界改看修為）；還沒量過體組成時來源列換成手動輸入的入口。
/// 底部浮著一顆「記一筆修煉」。記一筆與手動輸入都是彈出表單，掛在 PagesView。
struct RealmView: View {
    @Environment(AppFlow.self) private var flow
    /// 今天記的修煉，照記的先後排。資料庫只撈今天的，不在畫面裡篩全部（2026-11-26 性能審查）。
    @Query private var todayLifts: [LiftRecord]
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
                header
                if let realm = digest.realm {
                    SteleView(realm: realm, bodyDigest: digest.body, sex: digest.sex)
                    if let latest = digest.body {
                        SourceRow(
                            measurement: latest.measurement, source: latestSource,
                            today: digest.today, status: healthStatus
                        )
                    } else {
                        measureInvite
                    }
                } else {
                    emptyStele
                }
                stats
                TodayListView(digest: digest, lifts: todayLifts)
                    .padding(.top, RencanLayout.itemSpacing)
            }
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.bottom, RencanLayout.sectionSpacing)
        }
        .safeAreaInset(edge: .bottom) { logButton }
    }

    /// 頂列（2026-12-09 多米選改版 A）：頁首置中的「境界」兩字拿掉，宗門身分升到這一行，
    /// 沒有卡底，跟右上的分享修煉卡同一行，讓白卡往上貼、「還差」那句露在記一筆上方。
    /// 分享鈕 2026-11-19 多米選「一」；還沒量過、沒有境界碑時不放。
    private var header: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            sectLine
            if digest.realm != nil {
                ShareCardButton()
            }
        }
        .frame(minHeight: RencanLayout.tapTarget)
        .padding(.top, Metrics.headerTopInset)
    }

    /// 宗門身分、晉升進度、下一步（R2：2026-11-17 多米選放最上面，排法 11-18 多米親口）。
    /// 右邊用短句（digest.sectLineText：下一步，或回來的人看到的「都還在」），
    /// 由寬到窄試三種排法，句子永遠不會在右邊被拆成兩行
    /// （2026-11-18 多米看真機說被拆了）：一行排完 → 進度條換到第二行 → 句子也換到標題下面。
    /// 文字與百分比都是 Formulas.sectOf 算好的（digest.sect），這裡只排版。
    /// 畫面上沒有「境界」兩個字了，讀屏把這一行當頁標題，開頭先唸「境界」。
    private var sectLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: RencanLayout.itemSpacing) {
                sectTitle
                    .fixedSize()
                HStack(spacing: RencanLayout.groupSpacing) {
                    sectBar
                        .frame(minWidth: Metrics.sectBarMinimumWidth)
                    sectNext
                        .fixedSize()
                }
            }
            VStack(spacing: RencanLayout.itemSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: RencanLayout.groupSpacing) {
                    sectTitle
                        .fixedSize()
                    Spacer(minLength: 0)
                    sectNext
                        .fixedSize()
                }
                sectBar
            }
            VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
                sectTitle
                sectNext
                    .fixedSize(horizontal: false, vertical: true)
                sectBar
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("境界。宗門身分：\(digest.sect.title)。\(digest.sectLineSpoken)")
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("realm-sect")
    }

    /// 進度條填深一號的金棕：實心的產品色只留給記一筆（改 9）。
    private var sectBar: some View {
        ProgressBar(percent: digest.sect.progressPercent, fillColor: Color.rencan.strong)
    }

    private var sectTitle: some View {
        Text(digest.sect.title)
            .font(RencanType.term)
            .foregroundStyle(Color.rencan.strong)
            .lineLimit(1)
    }

    private var sectNext: some View {
        Text(digest.sectLineText)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
    }

    /// 有境界但還沒量過體組成（只記了修煉）：沒有量測可以放來源列，改放手動輸入的入口和一句為什麼要量。
    /// 健康 app 讀不到時跟空狀態一樣多一顆「去設定打開讀取」。
    private var measureInvite: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            Button("手動輸入體組成") {
                flow.sheet = .measurementForm
            }
            .buttonStyle(RencanSecondaryButtonStyle())
            Text("量過體組成，體魄也會算進修為")
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .multilineTextAlignment(.center)
            if healthStatus == .needsGuide {
                HealthGuideButton()
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// 一筆紀錄都沒有：雜役服立繪、一句說明、手動輸入的入口。健康 app 讀不到時照畫布 RealmEmpty
    /// 多一顆「去設定打開讀取」。
    private var emptyStele: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            Image(RencanPortrait.name(realmIndex: nil, sex: digest.sex ?? .male))
                .interpolation(.none)
                .resizable()
                .scaledToFill()
                .frame(
                    width: RencanLayout.portraitSize.width,
                    height: RencanLayout.portraitSize.height
                )
                .background(Color.rencan.tint)
                .clipShape(RoundedRectangle(cornerRadius: RencanLayout.portraitCornerRadius))
                .accessibilityLabel("雜役服人蔘立繪")
            Text("還沒開始修煉")
                .font(RencanType.title3)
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

    /// 這一週還沒練、以前練過時不放「本週 0 天」，只留累計（2026-11-25 多米定）。新手照舊兩格。
    /// 宗門身分那格 2026-12-09 拿掉（改版 A）：頂列已經寫了，同一頁不出現兩次。
    private var stats: some View {
        StatPanel {
            if digest.weekCount > 0 || digest.trainDays == 0 {
                StatCell(value: String(digest.weekCount), unit: "天", caption: "本週")
            }
            StatCell(value: String(digest.trainDays), unit: "天", caption: "累計修煉")
        }
    }

    /// 核心動作的入口：一顆膠囊浮在分頁列上方，跟分頁列隔開，兩邊看得到後面的內容。
    /// 2026-11-17 多米選的；原本是整條寬的按鈕墊一塊底色，看起來黏在分頁列上。
    /// 2026-12-09 加高到 60（改版 A），上面 8、下面 12 不變，離分頁列還是 12。
    private var logButton: some View {
        Button {
            flow.sheet = .liftForm
        } label: {
            Label("記一筆修煉", systemImage: "plus")
        }
        .buttonStyle(RencanFloatingButtonStyle())
        .padding(.top, RencanLayout.itemSpacing)
        .padding(.bottom, RencanLayout.groupSpacing)
    }
}
