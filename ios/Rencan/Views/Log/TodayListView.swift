import RencanCore
import SwiftData
import SwiftUI

/// 今天的修煉，彈出來的那一張（2026-12-23 多米定案介面重排）：從境界頁「今天」卡的第三列打開。
/// 原本這份清單直接排在境界頁最下面；搬進來之後境界頁第一屏只留「今天練了幾門」那一句。
/// 外框照其他只看不存的表單（左上「關閉」），內容就是 TodayListView。
struct TodayLiftsSheet: View {
    /// 今天記的修煉，照記的先後排。資料庫只撈今天的（跟境界頁同一種撈法）。
    @Query private var lifts: [LiftRecord]
    let digest: Digest

    init(digest: Digest) {
        self.digest = digest
        let today = digest.today
        let isToday = #Predicate<LiftRecord> { $0.day == today }
        _lifts = Query(filter: isToday, sort: \LiftRecord.createdAt)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: "今天的修煉", dismissLabel: "關閉")
            ScrollView {
                TodayListView(digest: digest, lifts: lifts)
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .padding(.top, RencanLayout.itemSpacing)
                    .padding(.bottom, RencanLayout.sectionSpacing)
            }
            .accessibilityIdentifier("today-list")
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
    }
}

/// 今天的修煉清單（住在 TodayLiftsSheet 裡；2026-12-23 以前直接排在境界頁，標題由表單的頂列寫）。
/// 點一筆進編輯；按住一筆跳出選單可以刪除，刪掉後表單收起來，境界頁底部出現「復原」5 秒（PRD S15）。
/// 原本寫的是左滑刪除，但那時它在境界頁，往左滑是換頁，同方向的手勢會被攔掉（2026-11-16 檢查線實測），
/// 所以改成按住。編輯表單裡也有刪除鈕，不會只有一條路。
struct TodayListView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(StoreService.self) private var store
    /// 一列的高度，跟著系統文字大小放大。
    @ScaledMetric private var rowHeight: CGFloat = 64
    let digest: Digest
    /// 今天記的修煉，照記的先後排。
    let lifts: [LiftRecord]

    var body: some View {
        if lifts.isEmpty {
            Text(emptyText)
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .rencanCard()
        } else {
            rows
        }
    }

    /// 今天還沒記時的那句話。離上次滿 21 天的人回來，先看到累計的天數還在（2026-11-25 多米定），
    /// 不寫停了幾天。
    private var emptyText: String {
        guard digest.isReturnDue else { return "今天還沒記。練完記最重那一組就好，三十秒。" }
        return "你的 \(digest.trainDays) 天修煉都還在，練一門就出關。"
    }

    /// 一張卡，裡面一列一筆。
    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(lifts) { record in
                if record.uid != lifts.first?.uid {
                    RowDivider()
                }
                row(record)
            }
        }
        .padding(.horizontal, RencanLayout.cardPadding)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    /// 點一下進編輯，按住跳出選單（編輯、刪除）。
    private func row(_ record: LiftRecord) -> some View {
        Button {
            flow.sheet = .editLift(record)
        } label: {
            LiftRow(record: record) {
                if let entry = record.entry, let level = digest.level(of: entry) {
                    RencanChip(text: Tables.levelNames[level])
                }
            }
            .frame(minHeight: rowHeight)
        }
        .buttonStyle(.plain)
        .accessibilityHint("點一下編輯，按住可以刪除")
        .contextMenu {
            Button {
                flow.sheet = .editLift(record)
            } label: {
                Label("編輯", systemImage: "pencil")
            }
            Button(role: .destructive) {
                delete(record)
            } label: {
                Label("刪除", systemImage: "trash")
            }
        }
    }

    /// 「復原」那一列與出錯的小提示都掛在境界頁上，表單開著會蓋住，
    /// 所以刪掉（或刪不掉）都先把表單收起來，跟編輯表單裡的刪除一樣。
    private func delete(_ record: LiftRecord) {
        do {
            let snapshot = try store.delete(record)
            flow.sheet = nil
            flow.undo = snapshot
        } catch {
            flow.sheet = nil
            flow.showError(error)
        }
    }
}
