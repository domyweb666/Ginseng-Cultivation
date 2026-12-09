import RencanCore
import SwiftData
import SwiftUI

private enum Metrics {
    /// 宗門小卡排成一行時，進度條最少要有這麼寬；放不下就把進度條換到第二行。
    static let sectBarMinimumWidth: CGFloat = 48
    /// 「境界」兩個字離頂端再往下多少（2026-11-18 多米看真機說太貼頂，沒有安全距離）
    static let headerTopInset: CGFloat = 16
}

/// 境界頁（中頁，照畫布 Main 與 RealmEmpty）：宗門小卡、境界碑、體組成來源列、三格天數、今天的修煉，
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
    /// 設定裡選的立繪造型（組塊 M1）
    let portraitStyle: PortraitStyle

    init(
        digest: Digest, latestSource: RecordSource?,
        healthStatus: HealthLinkStatus, portraitStyle: PortraitStyle
    ) {
        self.digest = digest
        self.latestSource = latestSource
        self.healthStatus = healthStatus
        self.portraitStyle = portraitStyle
        // 過了午夜 digest.today 會換，RootTabView 重畫時這裡跟著換成新的一天。
        let today = digest.today
        let isToday = #Predicate<LiftRecord> { $0.day == today }
        _todayLifts = Query(filter: isToday, sort: \LiftRecord.createdAt)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: RencanLayout.groupSpacing) {
                header
                sectLine
                if let realm = digest.realm {
                    SteleView(
                        realm: realm, bodyDigest: digest.body, sex: digest.sex,
                        style: portraitStyle
                    )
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

    /// 頁首置中的「境界」。換頁改由底部分頁列負責，原本左右兩顆圖示拿掉了。
    /// 右上角是分享修煉卡（2026-11-19 多米選「一」）；一筆紀錄都沒有、沒有境界碑時不放。
    private var header: some View {
        Text("境界")
            .font(RencanType.realmHeader)
            .foregroundStyle(Color.rencan.strong)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.tapTarget)
            .overlay(alignment: .trailing) {
                if digest.realm != nil {
                    ShareCardButton()
                }
            }
            .padding(.top, Metrics.headerTopInset)
    }

    /// 宗門身分的小卡，放在境界碑上面（2026-11-17 多米選的）：身分、晉升進度、下一步。
    /// 右邊用短句（digest.sectLineText：下一步，或回來的人看到的「都還在」），
    /// 由寬到窄試三種排法，句子永遠不會在右邊被拆成兩行
    /// （2026-11-18 多米看真機說被拆了）：一行排完 → 進度條換到第二行 → 句子也換到標題下面。
    /// 文字與百分比都是 Formulas.sectOf 算好的（digest.sect），這裡只排版。
    private var sectLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: RencanLayout.groupSpacing) {
                sectTitle
                    .fixedSize()
                ProgressBar(percent: digest.sect.progressPercent)
                    .frame(minWidth: Metrics.sectBarMinimumWidth)
                sectNext
                    .fixedSize()
            }
            VStack(spacing: RencanLayout.itemSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: RencanLayout.groupSpacing) {
                    sectTitle
                        .fixedSize()
                    Spacer(minLength: 0)
                    sectNext
                        .fixedSize()
                }
                ProgressBar(percent: digest.sect.progressPercent)
            }
            VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
                sectTitle
                sectNext
                    .fixedSize(horizontal: false, vertical: true)
                ProgressBar(percent: digest.sect.progressPercent)
            }
        }
        .rencanCard(verticalPadding: RencanLayout.panelPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("宗門身分：\(digest.sect.title)。\(digest.sectLineSpoken)")
        .accessibilityIdentifier("realm-sect")
    }

    private var sectTitle: some View {
        Text(digest.sect.title)
            .font(RencanType.term)
            .foregroundStyle(Color.rencan.strong)
            .lineLimit(1)
    }

    private var sectNext: some View {
        Text(digest.sectLineText)
            .font(RencanType.footnote)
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
            Image(
                RencanPortrait.name(
                    realmIndex: nil, sex: digest.sex ?? .male, style: portraitStyle
                )
            )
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

    /// 這一週還沒練、以前練過時不放「本週 0 天」，只留累計（2026-11-25 多米定）。新手照舊三格。
    private var stats: some View {
        StatPanel {
            if digest.weekCount > 0 || digest.trainDays == 0 {
                StatCell(value: String(digest.weekCount), unit: "天", caption: "本週")
            }
            StatCell(value: String(digest.trainDays), unit: "天", caption: "累計修煉")
            VStack(alignment: .leading, spacing: 0) {
                Text(digest.sect.title)
                    .font(RencanType.term)
                    .foregroundStyle(Color.rencan.strong)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
                Text("宗門身分")
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    /// 核心動作的入口：一顆膠囊浮在分頁列上方，跟分頁列隔開，兩邊看得到後面的內容。
    /// 2026-11-17 多米選的；原本是整條寬的按鈕墊一塊底色，看起來黏在分頁列上。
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
