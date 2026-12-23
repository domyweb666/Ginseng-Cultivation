import SwiftData
import SwiftUI

/// 這一塊自己的版面常數（數值照畫布 AnalysisGong 的「最近修煉」）。
private enum Metrics {
    /// 最多列幾筆（跟網頁版一樣）
    static let limit = 20
    /// 還沒按「顯示全部」時先列幾筆（2026-12-09 改版 A：原本 20 列夾在功法卡和說明中間，整段太長）
    static let collapsedCount = 5
    /// 區塊標題比卡片邊再縮進一點
    static let titleInset: CGFloat = 4
    /// 卡片的左右內距
    static let cardInset: CGFloat = 16
    /// 一列的最小高度與上下內距
    static let rowMinHeight: CGFloat = 60
    static let rowVerticalPadding: CGFloat = 10
}

/// 最近修煉（畫布 AnalysisGong）：最新的 20 筆，同一天的排在一起、新的在上，右邊寫日期。
/// 2026-12-23 介面重排：從功法段搬到分析頁第二層的「修煉天數」（AnalysisDaysSection）。
/// 先列 5 筆，最後一列是「顯示全部 N 筆」，點了原地展開（2026-12-09 改版 A）。
/// 點一列進編輯（PRD S15）；刪除在編輯表單裡，這裡不做左滑。
struct RecentLiftsList: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 最新的 20 筆，資料庫排好、只撈這幾筆。原本把全部紀錄排一次再取前 20（2026-11-26 性能審查）。
    @Query private var recent: [LiftRecord]
    /// 今天的日期字串；日期欄靠它決定寫「今天」還是「11/10」。
    let today: String
    /// 全部記過幾筆；超過 20 筆時展開也只列最新 20 筆，按鈕就不寫「全部」。
    let totalCount: Int
    /// 按過「顯示全部」了沒
    @State private var showsAll = false

    init(today: String, totalCount: Int) {
        self.today = today
        self.totalCount = totalCount
        _recent = Query(RecentLiftsList.newestFirstQuery(limit: Metrics.limit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: "最近修煉")
                .padding(.horizontal, Metrics.titleInset)
            if recent.isEmpty {
                emptyState
            } else {
                rows(recent)
            }
        }
    }

    /// 一筆都沒有時：一張卡裡只有那句話，靠左。
    private var emptyState: some View {
        Text(emptyText)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("gong-empty")
            .rencanCard()
    }

    /// 一筆都沒有時的那句話。網頁版叫人去「錄入」頁，這裡的入口是分頁列中間的加號。
    private var emptyText: String {
        let lead = "還沒有修煉紀錄。練完按下面的加號，"
        return lead + "記最重那一組，功法就會開始累積。"
    }

    /// 日期新的在上；同一天的，後記的在上（網頁版 byDate 再反過來的順序）。
    /// 單一功法頁列全部紀錄時也用這個順序，只是多一個「只要這一門」的條件、不限筆數。
    /// 日期是固定寬度的「yyyy-MM-dd」，資料庫照字串排跟照日期排一樣。
    static func newestFirstQuery(
        matching predicate: Predicate<LiftRecord>? = nil, limit: Int? = nil
    ) -> FetchDescriptor<LiftRecord> {
        let newestDay = SortDescriptor(\LiftRecord.day, order: .reverse)
        let latestRecorded = SortDescriptor(\LiftRecord.createdAt, order: .reverse)
        var descriptor = FetchDescriptor<LiftRecord>(
            predicate: predicate, sortBy: [newestDay, latestRecorded]
        )
        descriptor.fetchLimit = limit
        return descriptor
    }

    private func rows(_ recent: [LiftRecord]) -> some View {
        let isFolded = !showsAll && recent.count > Metrics.collapsedCount
        let shown = isFolded ? Array(recent.prefix(Metrics.collapsedCount)) : recent
        return VStack(spacing: 0) {
            ForEach(shown) { record in
                if record.uid != shown.first?.uid {
                    RowDivider()
                }
                row(record)
            }
            if isFolded {
                RowDivider()
                showAllButton(count: recent.count)
            }
        }
        .padding(.horizontal, Metrics.cardInset)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    private func row(_ record: LiftRecord) -> some View {
        Button {
            flow.sheet = .editLift(record)
        } label: {
            LiftRow(record: record) {
                Text(DayStamp.short(record.day, today: today))
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            .padding(.vertical, Metrics.rowVerticalPadding)
            .frame(minHeight: Metrics.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("編輯這一筆")
    }

    /// 第 6 列的文字按鈕：「顯示全部 13 筆」，點了把其他幾筆原地展開。
    /// 記過超過 20 筆時只撈得到最新 20 筆，寫「顯示最近 20 筆」，不說成全部。
    private func showAllButton(count: Int) -> some View {
        let title = totalCount > count ? "顯示最近 \(count) 筆" : "顯示全部 \(count) 筆"
        return Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds)) {
                showsAll = true
            }
        } label: {
            Text(title)
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.strong)
                .frame(maxWidth: .infinity, minHeight: RencanLayout.rowHeight, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("recent-show-all")
    }
}
