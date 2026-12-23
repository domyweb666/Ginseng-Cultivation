import RencanCore
import SwiftUI

/// 體組成那一列自己的版面常數與門檻。
private enum Metrics {
    /// 上次量測超過幾天算太久沒量（片 K3）
    static let staleAfterDays = 30
    /// 卡片的左右內距（跟下面的「今天」卡、週報卡對齊）與上下內距
    static let horizontalPadding: CGFloat = 16
    static let verticalPadding: CGFloat = 12
    /// 數字與下面那行小字之間
    static let lineSpacing: CGFloat = 2
    /// 「量體組成」那顆膠囊左右的內距
    static let buttonPadding: CGFloat = 16
}

/// 境界頁上跟健康 app 有關的字。畫布有的照畫布（RealmEmpty），沒有的是組塊 E 自己寫的。
enum HealthLinkText {
    static let guideButton = "去設定打開讀取"
    static let unreadable = "健康 app 讀不到體重和體脂。"
    static let failed = "健康 app 讀不出來，這是上次的數字。"
    /// 記一筆修煉或量一次體組成都會有境界（2026-12-09 境界改看修為），所以兩條路都講。
    private static let startHint = "記一筆修煉，或輸入一次體重和體脂率，境界馬上算給你看。"

    /// 一筆紀錄都沒有時那句說明。
    static func emptyHint(for status: HealthLinkStatus) -> String {
        switch status {
        case .needsGuide:
            return "健康 app 還沒開放讀取，可以去設定打開。" + startHint
        case .failed:
            return "健康 app 讀不出來。" + startHint
        case .idle, .reading:
            return startHint
        }
    }

    /// 太久沒量的提醒。不寫幾天（2026-11-25 多米定）。
    static let stale = "好一陣子沒量了，量一次看看境界有沒有動。"
}

/// 體組成那一列（2026-12-23 多米定案介面重排；原本叫來源列，照畫布 Main）：一張白卡一列，
/// 左邊最新一筆的數字與哪天量的，右邊一顆「量體組成」。還沒量過體組成（只記了修煉）也是這張卡，
/// 左邊換成「還沒量過體組成」與一句為什麼要量，右邊同一顆按鈕。
/// 字放大到左右放不下一行時，按鈕換到下一行。
/// 健康 app 讀不出來、或超過 30 天沒量時，要講的話接在下面那一行（片 K3、K4）；
/// 健康 app 讀不到時再多一行「去設定打開讀取」（片 E2）。
struct SourceRow: View {
    @Environment(AppFlow.self) private var flow
    /// 最新一筆量測；還沒量過是 nil。
    let measurement: MeasurementEntry?
    /// 這筆量測是手打的還是健康 app 帶進來的。
    let source: RecordSource?
    let today: String
    let status: HealthLinkStatus

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RencanLayout.groupSpacing) {
                    info
                    Spacer(minLength: 0)
                    measureButton
                }
                VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
                    info
                    measureButton
                }
            }
            if let note {
                Text(note)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if status == .needsGuide {
                guideLine
            }
        }
        .rencanCard(
            verticalPadding: Metrics.verticalPadding, horizontalPadding: Metrics.horizontalPadding
        )
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            Text(reading)
                .font(RencanType.callout)
            Text(caption)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("source-info")
    }

    /// 淺色底的膠囊，整顆都按得到。量過、沒量過都是同一顆，點了彈出量體組成的表單。
    private var measureButton: some View {
        Button {
            flow.sheet = .measurementForm
        } label: {
            Text("量體組成")
                .font(RencanType.callout)
                .foregroundStyle(Color.rencan.strong)
                .padding(.horizontal, Metrics.buttonPadding)
                .frame(minHeight: RencanLayout.tapTarget)
                .background(Color.rencan.soft, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("realm-measure")
    }

    /// 健康 app 讀不到時多出來的那一行：一句話加「去設定打開讀取」。
    private var guideLine: some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            Text(HealthLinkText.unreadable)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HealthGuideButton()
        }
    }

    /// 「70.4 公斤・體脂 14.2%」
    private var reading: String {
        guard let measurement else { return "還沒量過體組成" }
        let weight = Formulas.fmt(measurement.weightKg, digits: 1)
        let bodyFat = Formulas.fmt(measurement.bodyFatPercent, digits: 1)
        return "\(weight) 公斤・體脂 \(bodyFat)%"
    }

    /// 「12 月 13 日量的」；健康 app 帶進來的前面寫出來：「健康 app・12 月 13 日量的」。
    /// 手打的不寫來源，旁邊那顆按鈕就是手打的入口。
    private var caption: String {
        guard let measurement else { return "量過體組成，體魄也會算進修為" }
        let day = DayStamp.monthDay(measurement.date, today: today) + "量的"
        return source == .health ? "健康 app・" + day : day
    }

    /// 上次量測到今天過了幾天。日期在算 Digest 時已經檢查過，壞掉的話整頁會先顯示錯誤，
    /// 走不到這裡；真的算不出來就當作沒過幾天，不亂出提醒。還沒量過也不提醒。
    private var elapsedDays: Int {
        guard let measurement else { return 0 }
        do {
            return try Formulas.daysBetween(measurement.date, today)
        } catch {
            return 0
        }
    }

    private var isStale: Bool {
        elapsedDays > Metrics.staleAfterDays
    }

    /// 健康 app 讀不出來那句比「太久沒量」優先。兩句講的都是上一筆數字，還沒量過就不講。
    private var note: String? {
        guard measurement != nil else { return nil }
        if status == .failed { return HealthLinkText.failed }
        return isStale ? HealthLinkText.stale : nil
    }
}

/// 「去設定打開讀取」（畫布 RealmEmpty）：翻到這個 app 的設定頁，健康 app 那一區在那裡。
struct HealthGuideButton: View {
    @Environment(AppFlow.self) private var flow

    var body: some View {
        Button(HealthLinkText.guideButton) {
            withAnimation { flow.page = .settings }
        }
        .font(RencanType.callout)
        .foregroundStyle(Color.rencan.strong)
        .frame(minHeight: RencanLayout.tapTarget)
        .accessibilityIdentifier("health-guide")
    }
}
