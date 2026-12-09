import RencanCore
import SwiftUI

/// 版面數值照設計畫布「七個境界的深色卡」（390 寬；畫布是舊七境時畫的，版面沒變）。
private enum Metrics {
    /// 立繪四周露出底色的寬度、立繪的圓角（卡片圓角 24 減掉這一圈 7）、立繪與字之間
    static let framePadding: CGFloat = 7
    static let portraitCornerRadius: CGFloat = 17
    static let captionSpacing: CGFloat = 6
    /// 字那一列：左邊的內距、其餘三邊的內距（也是字與印章之間）
    static let captionLeading: CGFloat = 14
    static let captionPadding: CGFloat = 10
    /// 境界名與小字之間、境界名與期別之間、三角符號與小字之間
    static let nameSpacing: CGFloat = 2
    static let stageSpacing: CGFloat = 6
    static let warningSpacing: CGFloat = 4
    /// 紅印章
    static let sealSize: CGFloat = 34
    static let sealCornerRadius: CGFloat = 6
    /// 印章上的字，每個境界都刻「境」（境界的境）。
    /// 2026-11-19 多米改的：原本一境一個代表字（氣、基、丹……），他要每張卡統一。
    /// 更早刻壹到柒（第幾境），他看真機覺得看不懂。
    static let sealGlyph = "境"
    /// 深色卡最窄多寬：立繪加左右各一圈邊。立繪不能縮，縮了像素的格子就不齊。
    static let minimumWidth = RencanLayout.largePortraitSize.width + framePadding * 2
    /// 立繪左下角造型名那顆標籤：離立繪邊多遠、底色多不透明（要透一點看得到後面的地面）
    static let styleTagInset: CGFloat = 8
    static let styleTagOpacity: Double = 0.75
}

/// 境界碑：上面一張深色卡（立繪當主角，下面一列境界與期別、修為與根基、紅印章），
/// 下面一張白卡（距下一期還差多少修為、三期進度）。
/// 深色卡的底色跟著境界換，深淺色模式長一樣。
/// 境界看修為（2026-12-09，.vibe/修為制規則.md）：記過一筆修煉就有境界，還沒量過體組成時沒有根基那一句。
/// 體脂超過門檻時標「根基不穩」，白卡多一行說明；境界與進度照常，只是那次量測不算進體魄。
struct SteleView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let realm: RealmDigest
    /// 最新一筆量測的數字；還沒量過體組成是 nil。不叫 body：那是 View 自己要用的名字。
    let bodyDigest: BodyDigest?
    /// 規則引擎那邊性別可以是空的；進得了這一頁的人都選過了，真的沒有就照空狀態用男生那套立繪。
    let sex: Sex?
    /// 設定裡選的立繪造型（組塊 M1）
    let style: PortraitStyle
    /// 手機有沒有開低耗電模式。app 回到前景時重看一次。
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    /// 動畫從哪一刻起算
    @State private var animationStart = Date()
    /// 深色卡排完版有多寬。立繪上面露出的底色要跟左右一樣寬，左右多寬要量了才知道。
    @State private var heroWidth: CGFloat = 0

    var body: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            hero
            progress
                .rencanCard()
        }
    }

    private var standing: RealmStanding { realm.standing }

    private var portraitSex: Sex { sex ?? .male }

    private var hero: some View {
        VStack(spacing: Metrics.captionSpacing) {
            portrait
            caption
        }
        .padding([.horizontal, .bottom], Metrics.framePadding)
        .padding(.top, topInset)
        .frame(minWidth: Metrics.minimumWidth, maxWidth: .infinity)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { heroWidth = proxy.size.width }
                    .onChange(of: proxy.size.width) { _, width in heroWidth = width }
            }
        }
        // 陰影只掛在底色那塊圓角上。原本包住整張卡，立繪每換一格陰影就跟著重算（2026-11-26 性能審查）。
        // 立繪與字都在底色裡面，看起來一樣。不要加 .drawingGroup()，那會把整張動畫大圖先畫進暫存畫布。
        .background {
            RoundedRectangle(cornerRadius: RencanLayout.heroCornerRadius)
                .fill(Color.rencan.realmBase(standing.realmIndex))
                .shadow(
                    color: Color.rencan.shadow.opacity(RencanLayout.shadowOpacity),
                    radius: RencanLayout.shadowRadius,
                    y: RencanLayout.shadowY
                )
        }
        // 螢幕寬 375 的手機放不下最窄寬度：對外只佔拿到的寬，多出來的左右平均凸出去，
        // 不把整頁撐寬。
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("stele")
    }

    /// 立繪上面露出多少底色：跟左右一樣寬（2026-11-17 多米要的，原本上面固定 7、左右隨手機變寬）。
    /// 立繪寬度固定，卡片越寬左右露得越多。還沒量到寬度時先用最窄的那一圈。
    private var topInset: CGFloat {
        max(Metrics.framePadding, (heroWidth - RencanLayout.largePortraitSize.width) / 2)
    }

    /// 立繪要不要動。減少動態效果、低耗電、app 不在前景、跑自動測試時都放靜態圖。
    private var isAnimating: Bool {
        scenePhase == .active && !reduceMotion && !isLowPower && !UITestSupport.holdsPortraitStill
    }

    /// 現在看不看得到立繪：在境界頁、沒開表單、沒在慶祝。看不到時動畫停在當格，
    /// 不換成靜態圖（換圖那一下從表單後面看得到）。原本切到別頁還一直在換格（2026-11-26 性能審查）。
    private var isOnScreen: Bool {
        flow.page == .realm && flow.sheet == nil && flow.celebration == nil
    }

    /// 點立繪打開選造型頁（2026-11-18 多米選的 B 版），左下角寫現在是哪個造型。
    /// 動畫那張圖關掉了觸控，所以用 contentShape 講明整個立繪框都點得到。
    private var portrait: some View {
        Button {
            flow.sheet = .portraitStyle
        } label: {
            Group {
                if isAnimating {
                    animatedPortrait
                } else {
                    stillPortrait
                }
            }
            .overlay(alignment: .bottomLeading) { styleTag }
            .clipShape(RoundedRectangle(cornerRadius: Metrics.portraitCornerRadius))
            .contentShape(RoundedRectangle(cornerRadius: Metrics.portraitCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(standing.realm.name)期人蔘立繪，造型：\(style.displayName)")
        .accessibilityHint("打開選造型的頁面")
        .accessibilityIdentifier("portrait-style")
        .onChange(of: scenePhase) { _, _ in
            isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    /// 寫造型名不只寫「換造型」：沒買過的人看到「原版」，才會想到還有別的版本。「›」讓人知道點得下去。
    private var styleTag: some View {
        Text(style.displayName + " ›")
            .font(RencanType.footnote)
            .foregroundStyle(Color.rencan.realmName)
            .padding(.horizontal, RencanLayout.chipHorizontalPadding)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(
                Color.rencan.realmBase(standing.realmIndex).opacity(Metrics.styleTagOpacity),
                in: Capsule()
            )
            .padding(Metrics.styleTagInset)
    }

    private var stillPortrait: some View {
        Image(
            RencanPortrait.name(realmIndex: standing.realmIndex, sex: portraitSex, style: style)
        )
        .interpolation(.none)
        .resizable()
        .scaledToFill()
        .frame(
            width: RencanLayout.largePortraitSize.width,
            height: RencanLayout.largePortraitSize.height
        )
    }

    /// 動畫是一張格子圖。把整張圖放大到「一格剛好是立繪框那麼大」，移到現在要看的那一格，
    /// 框外面的切掉。圖比框大很多，所以關掉它的觸控，免得蓋住旁邊的按鈕。
    private var animatedPortrait: some View {
        let size = RencanLayout.largePortraitSize
        let columns = RencanPortrait.animationColumns
        let rows = RencanPortrait.animationRows
        let seconds = RencanPortrait.animationFrameSeconds
        let schedule = PortraitFrameSchedule(
            start: animationStart, interval: seconds, isPaused: !isOnScreen
        )
        return TimelineView(schedule) { context in
            let elapsed = context.date.timeIntervalSince(animationStart) / seconds
            let frame = Int(max(0, elapsed.rounded())) % (columns * rows)
            let name = RencanPortrait.animationName(
                realmIndex: standing.realmIndex, sex: portraitSex, style: style
            )
            Image(name)
                .interpolation(.none)
                .resizable()
                .frame(width: size.width * CGFloat(columns), height: size.height * CGFloat(rows))
                .offset(
                    x: -size.width * CGFloat(frame % columns),
                    y: -size.height * CGFloat(frame / columns)
                )
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .clipped()
                .allowsHitTesting(false)
        }
    }

    private var caption: some View {
        HStack(alignment: .center, spacing: Metrics.captionPadding) {
            VStack(alignment: .leading, spacing: Metrics.nameSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: Metrics.stageSpacing) {
                    Text(standing.realm.name)
                        .font(RencanType.realmName)
                    Text(Tables.stages[standing.stageIndex])
                        .font(RencanType.realmStage)
                }
                .foregroundStyle(Color.rencan.realmName)
                .accessibilityElement(children: .combine)
                statusLine
            }
            Spacer(minLength: 0)
            seal
        }
        .padding(.leading, Metrics.captionLeading)
        .padding([.trailing, .vertical], Metrics.captionPadding)
    }

    /// 修為，量過體組成的人後面接根基那一句。根基不穩時換成淺紅，前面加三角符號：
    /// app 原本的紅在深色底上看不清楚，符號是給分不出紅色的人看的。
    private var statusLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.warningSpacing) {
            if isUnstable {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            Text(statusText)
        }
        .font(RencanType.footnote)
        .foregroundStyle(
            isUnstable
                ? Color.rencan.realmWarning : Color.rencan.realmSub(standing.realmIndex)
        )
    }

    /// 最新那筆量測的體脂超過門檻。還沒量過不算不穩。
    private var isUnstable: Bool { bodyDigest?.isStable == false }

    /// 先接成字串再給 Text：直接把整數寫進 Text 的字面值，系統會自己加千分位。
    private var statusText: String {
        let points = "修為 " + String(realm.cultivation.total)
        guard let bodyDigest else { return points }
        return points + "・" + gateText(bodyDigest)
    }

    /// 純裝飾，旁白不唸。
    private var seal: some View {
        Text(Metrics.sealGlyph)
            .font(RencanType.seal)
            .foregroundStyle(Color.rencan.onSeal)
            .frame(width: Metrics.sealSize, height: Metrics.sealSize)
            .background(
                Color.rencan.seal, in: RoundedRectangle(cornerRadius: Metrics.sealCornerRadius)
            )
            .accessibilityHidden(true)
    }

    /// 根基那一句（照網頁版 index.html L357–361，「偏低」那種 2026-11-23 拿掉）。
    private func gateText(_ latest: BodyDigest) -> String {
        let bodyFat = Formulas.fmt(latest.measurement.bodyFatPercent, digits: 1)
        switch latest.gate {
        case .stable:
            return "根基穩固・體脂 \(bodyFat)%"
        case .wavering:
            return "根基浮動・體脂 \(bodyFat)%"
        case .unstable:
            return "根基不穩・體脂 \(bodyFat)%"
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            if let gap = realm.gap {
                HStack(alignment: .firstTextBaseline) {
                    Text("下一期 " + gap.nextLabel)
                        .font(RencanType.subheadline)
                        .foregroundStyle(Color.rencan.textSecondary)
                    Spacer()
                    Text("還差 " + String(gap.pointsNeeded) + " 修為")
                        .font(RencanType.headline)
                }
            } else {
                // 沒有下一期就是最高的那一期，名字照規則引擎給的寫。
                Text("已達" + standing.label)
                    .font(RencanType.headline)
            }
            stageBars
            if let gateNote {
                Text(gateNote)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.destructive)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// 根基不穩時白卡最下面那一行：體脂要降到哪裡、還差多少。根基沒問題、還沒量過都是 nil。
    private var gateNote: String? {
        guard let bodyDigest, let sex, case .unstable(let overBy) = bodyDigest.gate else {
            return nil
        }
        let limit = Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
        let over = Formulas.fmt(overBy, digits: 1)
        return "體脂降到 \(limit)% 以下，體魄才算進修為，還差 \(over)%"
    }

    /// 初期、中期、後期三格：過了的填滿，現在這一期照比例，還沒到的空著。
    private var stageBars: some View {
        HStack(spacing: RencanLayout.barGap) {
            ForEach(Tables.stages.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: RencanLayout.chipVerticalPadding) {
                    ProgressBar(percent: percent(ofStage: index))
                    Text(Tables.stages[index])
                        .font(RencanType.caption)
                        .foregroundStyle(
                            index == standing.stageIndex
                                ? Color.rencan.textPrimary : Color.rencan.textSecondary
                        )
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(progressLabel)
    }

    private func percent(ofStage index: Int) -> Double {
        if index < standing.stageIndex { return 100 }
        return index == standing.stageIndex ? realm.stagePercent : 0
    }

    private var progressLabel: String {
        let stage = Tables.stages[standing.stageIndex]
        let walked = Formulas.fmt(realm.stagePercent, digits: 0)
        return "\(standing.realm.name)\(stage)走了百分之 \(walked)"
    }
}

/// 立繪動畫的換格時刻：從 start 起每 interval 秒一格，跟原本用的 .periodic 一樣，格子照舊對齊。
/// 暫停時只給目前這一格的時刻，畫面停在當格、不再換；恢復時從現在這格接著走。
struct PortraitFrameSchedule: TimelineSchedule {
    let start: Date
    let interval: TimeInterval
    let isPaused: Bool

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> AnyIterator<Date> {
        let passed = max(0, startDate.timeIntervalSince(start))
        var next = start.addingTimeInterval((passed / interval).rounded(.down) * interval)
        if isPaused {
            var isDone = false
            return AnyIterator {
                guard !isDone else { return nil }
                isDone = true
                return next
            }
        }
        return AnyIterator {
            let current = next
            next = next.addingTimeInterval(interval)
            return current
        }
    }
}
