import RencanCore
import SwiftUI

/// 這張卡自己的版面常數（數值照畫布 AnalysisGong 的功法卡）。
private enum Metrics {
    /// 走勢線的高度
    static let sparklineHeight: CGFloat = 30
    /// 卡的內距（2026-12-09 改版 A 由 14 改 16）
    static let cardPadding: CGFloat = 16
    /// 「再加幾公斤」和底下「上次 X」貼近一點，看得出是同一組
    static let footerGap: CGFloat = 4
    /// 翻面：轉到側面看不見、再從另一邊轉回來，各用這麼久
    static let flipHalfSeconds: Double = 0.18
    /// 側面是 90 度
    static let flipEdgeDegrees: Double = 90
    /// 記下之後等表單收下去才翻，不然翻的時候卡還被表單蓋著
    static let flipDelaySeconds: Double = 0.45
    /// 翻的時候近大遠小的程度（系統預設值的一半，卡不會歪得太誇張）
    static let flipPerspective: CGFloat = 0.5
}

/// 分析頁第二層「功法」的一張功法卡：功法名、等級、五階進度、最佳 1RM 與幾倍體重、走勢線、離下一階多遠、
/// 上次練是哪天。整張是一顆按鈕，點了彈出這門功法的走勢與全部紀錄（MoveDetailView）。
/// 右上角的箭頭是讓人看得出點得開（2026-12-09 改版 A）。
/// 2026-12-20 手感層「翻面的功法卡」：這門多了一筆紀錄時卡翻一面，等級升了的話五階進度往前推一格。
/// 開了減少動態效果就不翻，數字直接換。
struct MoveCardView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 翻面轉到幾度；平常是 0。
    @State private var flipDegrees: Double = 0
    let card: MoveCard
    /// 這門最晚那筆的日期（yyyy-MM-dd）；沒紀錄時為 nil，不寫「上次」那一行。
    let lastDay: String?
    /// 今天的日期字串；「上次」那一行靠它決定寫「今天」還是「11 月 19 日」。
    let today: String

    var body: some View {
        Button {
            flow.sheet = .moveDetail(card.move.key)
        } label: {
            VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
                header
                SegmentBar(
                    total: card.move.thresholds.count, filled: card.level,
                    fillColor: Color.rencan.strong
                )
                .animation(
                    reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds),
                    value: card.level
                )
                if let oneRepMaxText = card.oneRepMaxText, let ratioText = card.ratioText {
                    numbers(oneRepMaxText: oneRepMaxText, ratioText: ratioText)
                    Sparkline(values: card.history, label: card.trendText)
                        .frame(height: Metrics.sparklineHeight)
                }
                footer
            }
            .padding(Metrics.cardPadding)
            // 同一排兩張卡要一樣高：內容少的那張把底拉到跟旁邊一樣（GongView 的 cardRow）。
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenLabel)
        .accessibilityHint("看這門功法的變化和全部紀錄")
        .accessibilityIdentifier("move-card-" + card.move.key.rawValue)
        .rotation3DEffect(
            .degrees(flipDegrees), axis: (x: 0, y: 1, z: 0),
            perspective: Metrics.flipPerspective
        )
        .onChange(of: card.history.count) { oldCount, newCount in
            // 多一筆才翻；刪掉一筆不翻。
            guard newCount > oldCount, !reduceMotion else { return }
            Task {
                await flip()
            }
        }
    }

    /// 翻一面：先轉到側面，換到另一邊的側面，再轉回正面。不擋任何操作，卡照樣點得開。
    @MainActor
    private func flip() async {
        guard await Task.pause(seconds: Metrics.flipDelaySeconds) else { return }
        withAnimation(.easeIn(duration: Metrics.flipHalfSeconds)) {
            flipDegrees = Metrics.flipEdgeDegrees
        } completion: {
            flipDegrees = -Metrics.flipEdgeDegrees
            withAnimation(.easeOut(duration: Metrics.flipHalfSeconds)) {
                flipDegrees = 0
            }
        }
    }

    /// 功法名和等級排同一行，現代名稱自己一行佔滿卡寬（2026-11-18 多米選的 A 版）。
    /// 原本現代名稱跟功法名疊在左邊、被右邊的等級擠窄，「羅馬尼亞硬舉」會拆成三行。
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: RencanLayout.itemSpacing) {
                Text(card.move.artName)
                    .font(RencanType.term)
                    .foregroundStyle(Color.rencan.strong)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
                Spacer(minLength: 0)
                RencanChip(text: card.levelName)
                    .fixedSize()
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
                    .accessibilityHidden(true)
            }
            Text(card.move.name)
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
        }
    }

    private func numbers(oneRepMaxText: String, ratioText: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(oneRepMaxText)
                .font(RencanType.headline)
            Text(ratioText)
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
        }
    }

    /// 最下面：離下一階多遠，底下一行「上次 今天」（2026-12-09 改版 A：看得出多久沒練）。
    private var footer: some View {
        VStack(alignment: .leading, spacing: Metrics.footerGap) {
            Text(card.statusText)
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
            if let lastText {
                Text(lastText)
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
    }

    /// 「上次 今天」或「上次 11 月 19 日」。日期寫法跟記一筆表單的「上次」一樣（LiftText.last）。
    private var lastText: String? {
        guard let lastDay else { return nil }
        let day = lastDay == today ? "今天" : DayStamp.monthDay(lastDay, today: today)
        return "上次 " + day
    }

    /// 整張卡念給 VoiceOver 的一句話（畫布的寫法：「坐馬樁 大成，五格亮 3 格」再接數字）。
    private var spokenLabel: String {
        let move = card.move
        var parts = [move.artName + "・" + move.name, card.levelName]
        parts.append("\(move.thresholds.count) 格亮 \(card.level) 格")
        if let oneRepMaxText = card.oneRepMaxText, let ratioText = card.ratioText {
            parts.append(oneRepMaxText)
            parts.append(ratioText)
            parts.append(card.trendText)
        }
        parts.append(card.statusText)
        if let lastText {
            parts.append(lastText)
        }
        return parts.joined(separator: "，")
    }
}

/// 功法卡上的字怎麼寫，功法卡與單一功法頁共用。數字都是 Digest 算好的，這裡只把它寫成字。
/// 居家功法（2026-12-12）沒有公斤：最佳那格寫「最佳 40 下」「最佳撐 60 秒」，下面一行寫怎麼看。
extension MoveCard {
    /// 「1RM 105 公斤」。沒有紀錄、或還沒量過體重算不出來時為 nil。
    var oneRepMaxText: String? {
        guard let best else { return nil }
        switch move.unit {
        case .reps:
            return "最佳 \(best.lift.reps) 下"
        case .seconds:
            return "最佳撐 \(best.lift.reps) 秒"
        case .load:
            return "大概最重 \(Formulas.fmt(best.estimatedOneRepMaxKg, digits: 0)) 公斤"
        }
    }

    /// 「1.46 倍體重」；居家寫「一組做幾下」「撐幾秒」。
    var ratioText: String? {
        guard let best else { return nil }
        switch move.unit {
        case .reps:
            return "看一組做幾下"
        case .seconds:
            return "看一次撐幾秒"
        case .load:
            return "\(Formulas.fmt(best.ratio, digits: 2)) 倍體重"
        }
    }

    /// 走勢的單位：槓鈴是公斤，居家是下、秒。
    private var historyUnit: String {
        switch move.unit {
        case .reps:
            return "下"
        case .seconds:
            return "秒"
        case .load:
            return "公斤"
        }
    }

    /// 走勢那條線畫的是什麼：「1RM」「次數」「秒數」。
    var historyName: String {
        switch move.unit {
        case .reps:
            return "次數"
        case .seconds:
            return "秒數"
        case .load:
            return "大概最重"
        }
    }

    /// 卡片最下面那一句，四選一。
    var statusText: String {
        guard hasRecords else { return "還沒有紀錄" }
        guard best != nil else { return "先量一次體重" }
        guard let nextName = nextLevelName else { return "已到化境" }
        switch move.unit {
        case .reps:
            guard let count = countToNextLevel else { return "已到化境" }
            return "再做 \(count) 下升\(nextName)"
        case .seconds:
            guard let count = countToNextLevel else { return "已到化境" }
            return "再撐 \(count) 秒升\(nextName)"
        case .load:
            guard let needed = kgToNextLevel else { return "已到化境" }
            return "再加 \(needed) 公斤升\(nextName)"
        }
    }

    /// 走勢寫成一句話：VoiceOver 念走勢線用，單一功法頁的走勢圖底下也寫這句。
    var trendText: String {
        guard let first = history.first, let last = history.last else { return "還畫不出變化" }
        let latest = Formulas.fmt(last, digits: 0) + " " + historyUnit
        guard history.count > 1 else { return "\(historyName) 變化，只有 1 筆，\(latest)" }
        let earliest = Formulas.fmt(first, digits: 0) + " " + historyUnit
        return "\(historyName) 變化，共 \(history.count) 筆，從 \(earliest)到 \(latest)"
    }
}
