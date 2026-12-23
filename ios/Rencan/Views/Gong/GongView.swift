import RencanCore
import SwiftUI

/// 這一段自己的版面常數（數值照畫布 AnalysisGong）。
private enum Metrics {
    /// 功法卡排幾欄
    static let columnCount = 2
    /// 區塊標題比卡片邊再縮進一點
    static let titleInset: CGFloat = 4
    /// 刻度條離上面的雷達圖多遠
    static let scaleRadarGap: CGFloat = 40
    /// 雷達圖下面的刻度條：最裡圈的點多大、往外一圈大多少、點的框線、點與字之間、兩端的「內」「外」離刻度多遠
    static let scaleDotBase: CGFloat = 5
    static let scaleDotStep: CGFloat = 1.6
    static let scaleDotStroke: CGFloat = 1.5
    static let scaleLabelGap: CGFloat = 3
    static let scaleEndGap: CGFloat = 6
    /// 串起五個點的細線：從第一格中心畫到最後一格中心，五格平分，所以兩端各縮半格（十分之一）
    static let scaleLineInset: CGFloat = 0.1
    /// 「還沒練過」那張收合卡的內距
    static let collapsedPadding: CGFloat = 16
    /// 收合卡展開後一格的左右內距
    static let cellPadding: CGFloat = 12
}

/// 分析頁第二層的「功法」（2026-12-09 改版 A，畫板 gong-A、gong-A-scroll）：功法雷達、三格統計、
/// 十九門功法（練過的攤開排兩欄，沒練過的收成一張卡）、等級怎麼算。
/// 2026-12-23 介面重排（多米定案）：原本是分析頁的功法段、雷達在第一屏；現在第一層只剩一張結論卡，
/// 點了才進這一頁。「最近修煉」搬到修煉天數那一頁（AnalysisDaysSection）。
/// 放在 AnalysisDetailPage 的 ScrollView 裡，所以自己不捲動。數字全部來自 Digest，這裡只排版。
/// 一筆修煉都沒有時，三格是 0、十九門都收在「還沒練過」那張卡裡。
struct GongView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let digest: Digest
    /// 「還沒練過的幾門」那張卡展開了沒
    @State private var showsUntrained = false
    /// 雷達看哪一張；nil 是還沒點過，看最近練過的那一張
    @State private var pickedPage: RadarPage?

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
            radar
            GongStats(digest: digest)
            moveCards
            GongRulesCard(sex: digest.sex)
        }
    }

    /// 雷達圖排第一塊、三格統計移到它下面：打開這一頁第一屏就看得到整張雷達連刻度條
    /// （2026-12-09 改版 A；原本排在三格下面，刻度條被分頁列蓋住）。
    /// 2026-12-13 多米選方向 A：十九根軸擠成一團，改成上面一排按鈕，一次只畫一部分；
    /// 2026-12-15 多米看過真機：不要分四排，分兩張就好，腿推拉十二門一張（直寫，跟加居家之前一樣）、
    /// 居家七門一張。兩張的概況放在雷達卡下面另一張小卡，雷達才不會被推出第一屏。
    private var radar: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: "功法雷達")
                .padding(.horizontal, Metrics.titleInset)
            VStack(spacing: RencanLayout.groupSpacing) {
                // 刻度條離雷達圖 40（2026-11-23 多米看過整頁的五種排法選一）：原本 8、後來 20，
                // 最下面那個功法名都還懸在刻度上方，像刻度的標題。
                VStack(spacing: Metrics.scaleRadarGap) {
                    VStack(spacing: RencanLayout.groupSpacing) {
                        RencanSegmentedControl(
                            title: "雷達看哪一張", options: RadarPage.allCases,
                            selection: radarPageBinding
                        )
                        MoveRadar(
                            cards: digest.moveCards.filter { radarPage.holds($0.move.group) },
                            writesNamesVertically: radarPage == .gym
                        )
                    }
                    levelScale
                }
                .rencanCard()
                RadarPageTable(
                    cards: digest.moveCards, current: radarPage, onPick: { pickedPage = $0 }
                )
            }
        }
    }

    /// 雷達現在看的那一張：點過就照點的，沒點過看最近練過的那一張。
    private var radarPage: RadarPage {
        pickedPage ?? latestPage
    }

    private var radarPageBinding: Binding<RadarPage> {
        Binding(get: { radarPage }, set: { pickedPage = $0 })
    }

    /// 最晚那筆修煉在哪一張，一筆都沒有就看健身房那張。這裡只找最晚的日期，不算等級。
    private var latestPage: RadarPage {
        guard let latest = digest.lifts.max(by: { $0.date < $1.date }) else { return .gym }
        guard let group = Tables.moves.first(where: { $0.key == latest.move })?.group else {
            return .gym
        }
        return RadarPage.allCases.first { $0.holds(group) } ?? .gym
    }

    /// 雷達圖下面講一次五圈是哪五階（軸端不寫等級，2026-11-18 丙版）。
    /// 原本是一句「由內到外：入門・小成・大成・圓滿・化境」，字一大就折行、「化境」掉到第二行；
    /// 改成一排刻度：點由小到大，左寫「內」右寫「外」（2026-11-19 多米選 1 號）。
    private var levelScale: some View {
        let levels = Array(Tables.levelNames.dropFirst())
        let largestDot = Metrics.scaleDotBase + Metrics.scaleDotStep * CGFloat(levels.count - 1)
        return HStack(alignment: .top, spacing: Metrics.scaleEndGap) {
            scaleEnd("內")
            HStack(spacing: 0) {
                ForEach(levels.indices, id: \.self) { index in
                    VStack(spacing: Metrics.scaleLabelGap) {
                        let size = Metrics.scaleDotBase + Metrics.scaleDotStep * CGFloat(index)
                        Circle()
                            .strokeBorder(Color.rencan.strong, lineWidth: Metrics.scaleDotStroke)
                            .background(Circle().fill(Color.rencan.surface))
                            .frame(width: size, height: size)
                            .frame(height: largestDot)
                        Text(levels[index])
                            .font(RencanType.caption)
                            .foregroundStyle(Color.rencan.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(RencanLayout.minimumTextScale)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .background(alignment: .top) {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(Color.rencan.separator)
                        .frame(
                            width: proxy.size.width * (1 - Metrics.scaleLineInset * 2),
                            height: Metrics.scaleDotStroke
                        )
                        .position(x: proxy.size.width / 2, y: largestDot / 2)
                }
            }
            scaleEnd("外")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("五圈由內到外：" + levels.joined(separator: "、"))
    }

    /// 刻度條兩端的「內」「外」，跟點那一列靠上對齊。原本用 textTertiary 比階名淡，
    /// 但那個色只准畫裝飾，寫字對比不夠，改成跟階名一樣（2026-12-09 改版 A）。
    private func scaleEnd(_ text: String) -> some View {
        Text(text)
            .font(RencanType.caption)
            .foregroundStyle(Color.rencan.textSecondary)
    }

    /// 十九門功法：練過的照腿推拉居家的順序攤開排兩欄，沒練過的收成最後一張卡（2026-12-09 改版 A：
    /// 原本八張「未入門」一路排下去，練過的被擠散，整段捲很長）。
    private var moveCards: some View {
        let trained = digest.moveCards.filter(\.hasRecords)
        let untrained = digest.moveCards.filter { !$0.hasRecords }
        let lastDays = lastDayByMove
        return VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: "十九門功法")
                .padding(.horizontal, Metrics.titleInset)
            VStack(spacing: RencanLayout.groupSpacing) {
                ForEach(rowStarts(of: trained), id: \.self) { start in
                    cardRow(trained, from: start, lastDays: lastDays)
                }
                if !untrained.isEmpty {
                    untrainedCard(untrained)
                }
            }
        }
    }

    /// 每門功法最晚那筆的日期，功法卡上「上次」那一行用。這裡只是找最晚的日期，不算等級。
    /// 日期是固定寬度的「yyyy-MM-dd」，照字串比就是照日期比。
    private var lastDayByMove: [MoveKey: String] {
        Dictionary(digest.lifts.map { ($0.move, $0.date) }, uniquingKeysWith: { max($0, $1) })
    }

    /// 每一排第一張卡在 cards 裡的位置（0、2、4）。
    private func rowStarts(of cards: [MoveCard]) -> [Int] {
        Array(stride(from: 0, to: cards.count, by: Metrics.columnCount))
    }

    /// 一排兩張。fixedSize 讓這一排先量出最高那張的高度，再叫兩張都撐到那麼高。
    /// 練過的是單數時最後一排只有一張，旁邊補一格空白，卡才不會撐滿整排。
    private func cardRow(
        _ cards: [MoveCard], from start: Int, lastDays: [MoveKey: String]
    ) -> some View {
        let end = min(start + Metrics.columnCount, cards.count)
        return HStack(alignment: .top, spacing: RencanLayout.groupSpacing) {
            ForEach(cards[start..<end], id: \.move.key) { card in
                MoveCardView(card: card, lastDay: lastDays[card.move.key], today: digest.today)
            }
            if end - start < Metrics.columnCount {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 還沒練過的收成一張卡：標題寫幾門、底下直接列出名字，點了原地展開成兩欄小格，
    /// 每格點了跟功法卡一樣看那一門。名字留在卡上，收起來也知道是哪幾門。
    private func untrainedCard(_ cards: [MoveCard]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(expandAnimation) {
                    showsUntrained.toggle()
                }
            } label: {
                untrainedSummary(cards)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(untrainedSpokenLabel(cards))
            .accessibilityHint(showsUntrained ? "收起來" : "展開看這幾門")
            .accessibilityIdentifier("gong-untrained")
            if showsUntrained {
                untrainedGrid(cards)
                    .padding([.horizontal, .bottom], Metrics.collapsedPadding)
            }
        }
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    /// 開了減少動態效果就直接換。
    private var expandAnimation: Animation? {
        reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds)
    }

    /// 收合卡的上半：「還沒練過的 15 門」加箭頭；收著的時候底下列出名字。
    private func untrainedSummary(_ cards: [MoveCard]) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            HStack(spacing: RencanLayout.itemSpacing) {
                Text(untrainedTitle(cards))
                    .font(RencanType.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rencan.textPrimary)
                Spacer(minLength: 0)
                Image(systemName: showsUntrained ? "chevron.up" : "chevron.down")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
            }
            if !showsUntrained {
                Text(untrainedNames(cards))
                    .font(RencanType.radarLabel)
                    .foregroundStyle(Color.rencan.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(Metrics.collapsedPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func untrainedTitle(_ cards: [MoveCard]) -> String {
        "還沒練過的 \(cards.count) 門"
    }

    private func untrainedNames(_ cards: [MoveCard]) -> String {
        cards.map(\.move.artName).joined(separator: "、")
    }

    private func untrainedSpokenLabel(_ cards: [MoveCard]) -> String {
        untrainedTitle(cards) + "：" + untrainedNames(cards)
    }

    /// 展開後排兩欄，跟上面的功法卡同一個欄數與間距。
    private func untrainedGrid(_ cards: [MoveCard]) -> some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: RencanLayout.groupSpacing),
            count: Metrics.columnCount
        )
        return LazyVGrid(
            columns: columns, alignment: .leading, spacing: RencanLayout.groupSpacing
        ) {
            ForEach(cards, id: \.move.key) { card in
                untrainedCell(card)
            }
        }
    }

    /// 展開後的一格：功法名一行、現代名一行，淡灰底、沒有陰影。點了看那一門（還沒有紀錄的那一頁）。
    private func untrainedCell(_ card: MoveCard) -> some View {
        Button {
            flow.sheet = .moveDetail(card.move.key)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(card.move.artName)
                    .font(RencanType.termBody)
                    .foregroundStyle(Color.rencan.textPrimary)
                Text(card.move.name)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(RencanLayout.minimumTextScale)
            }
            .padding(.horizontal, Metrics.cellPadding)
            .padding(.vertical, RencanLayout.itemSpacing)
            .frame(
                maxWidth: .infinity, minHeight: RencanLayout.moveButtonHeight, alignment: .leading
            )
            .background(
                Color.rencan.surfaceMuted,
                in: RoundedRectangle(cornerRadius: RencanLayout.fieldCornerRadius)
            )
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.fieldCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(card.move.artName + "・" + card.move.name + "，還沒有紀錄")
        .accessibilityHint("看這門功法")
        .accessibilityIdentifier("move-card-" + card.move.key.rawValue)
    }
}

/// 功法雷達分哪兩張（2026-12-15 多米）：要器材的腿、推、拉三排合一張，居家一張。
/// rawValue 是分段按鈕與小表上寫的字（原本寫「腿推拉」，多米說換個名稱，選了「健身房」）。
enum RadarPage: String, CaseIterable {
    case gym = "健身房"
    case home = "居家"

    /// 這一排的功法畫在這一張上嗎。哪三排要器材照 Tables 的 gymRows。
    func holds(_ group: MoveGroup) -> Bool {
        MoveGroup.gymRows.contains(group) == (self == .gym)
    }
}

/// 雷達卡下面的兩張小表（2026-12-13 方向 A 原本列四排，2026-12-15 跟著雷達改成兩張）：
/// 每張幾門、練過的最高到哪一階，雷達現在看的那一張用深金色標出來，點一列切到那一張。
/// 等級都是 Digest 給的，這裡只挑最高的那個字。
private struct RadarPageTable: View {
    let cards: [MoveCard]
    let current: RadarPage
    let onPick: (RadarPage) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(RadarPage.allCases, id: \.self) { page in
                row(page)
            }
        }
        .rencanCard(verticalPadding: RencanLayout.itemSpacing)
    }

    private func row(_ page: RadarPage) -> some View {
        let isCurrent = page == current
        let text = summary(page)
        return Button {
            onPick(page)
        } label: {
            HStack(spacing: RencanLayout.itemSpacing) {
                Text(page.rawValue)
                    .foregroundStyle(isCurrent ? Color.rencan.strong : Color.rencan.textPrimary)
                Spacer(minLength: 0)
                Text(text)
                    .foregroundStyle(isCurrent ? Color.rencan.strong : Color.rencan.textSecondary)
            }
            .font(isCurrent ? RencanType.subheadline.weight(.semibold) : RencanType.subheadline)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.tapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(page.rawValue + "，" + text)
        .accessibilityHint("雷達切到這一張")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier("radar-page-" + page.rawValue)
    }

    /// 「12 門・最高 大成」；那張一門都還沒練寫「7 門・還沒練」。
    private func summary(_ page: RadarPage) -> String {
        let pageCards = cards.filter { page.holds($0.move.group) }
        let total = "\(pageCards.count) 門"
        guard let top = pageCards.filter(\.hasRecords).max(by: { $0.level < $1.level }) else {
            return total + "・還沒練"
        }
        return total + "・最高 " + top.levelName
    }
}
