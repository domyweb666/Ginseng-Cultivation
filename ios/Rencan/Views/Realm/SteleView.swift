import RencanCore
import SwiftUI

/// 版面數值照設計畫布「七個境界的深色卡」（390 寬；畫布是舊七境時畫的，版面沒變）。
private enum Metrics {
    /// 立繪四周露出底色的寬度、立繪的圓角（卡片圓角 24 減掉這一圈 7）、立繪與字之間
    static let framePadding: CGFloat = 7
    static let portraitCornerRadius: CGFloat = 17
    static let captionSpacing: CGFloat = 6
    /// 立繪下面的字與進度那一塊：左右的內距、上下的內距（也是字與印章之間）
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
    /// 立繪只露一條橫幅（2026-12-23 多米定案的畫布）：寬撐滿卡內，高是寬除以這個數。
    /// 整張立繪 420 高，會把「今天」卡擠出第一屏。
    static let bannerRatio: CGFloat = 2.4
    /// 立繪原圖的高是寬的幾倍（4:5）
    static let portraitRatio = fullSize.height / fullSize.width
    private static let fullSize = RencanLayout.largePortraitSize
    /// 橫幅的正中間對著立繪由上往下幾成的地方，一境一個，要看得到人蔘精的臉。
    /// 築基的人蔘精畫在下半張（上面是鍋），所以對得比較低；金丹照畫布露出鍋蓋的牙齒與臉；
    /// 元嬰以後臉都在上面三分之一，連頭上的紅果一起露出來。影片與靜態圖同一個裁法。
    static let bannerFocus: [CGFloat] = [0.56, 0.37, 0.33, 0.33, 0.33, 0.33]
    /// 三期進度條：還沒走到的那段是境界名的顏色調淡；根基不穩時走過的那段也調淡
    static let trackOpacity: Double = 0.25
    static let mutedOpacity: Double = 0.55
    static let fullPercent: Double = 100
}

/// 境界碑：一張深色卡（2026-12-23 多米定案介面重排，原本下面還有一張白卡）。
/// 立繪當主角；下面是境界與期別、紅印章，一行宗門身分（原本在頁面頂列）、一行根基，
/// 再下面是這一期的進度：離下一期、走了幾成、三期進度條。
/// 深色卡的底色跟著境界換，深淺色模式長一樣，所以卡上的字與進度條都用境界碑自己的顏色。
/// 境界看修為（2026-12-09，.vibe/修為制規則.md）：記過一筆修煉就有境界，還沒量過體組成時沒有根基那一句。
/// 體脂超過門檻時標「根基不穩」，最下面多一行說明；境界與進度照常，只是那次量測不算進體魄。
struct SteleView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let realm: RealmDigest
    /// 宗門身分、最新一筆量測、性別都從這裡拿。
    let digest: Digest
    /// 手機有沒有開低耗電模式。app 回到前景時重看一次。
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        hero
    }

    private var standing: RealmStanding { realm.standing }

    /// 最新一筆量測的數字；還沒量過體組成是 nil。不叫 body：那是 View 自己要用的名字。
    private var bodyDigest: BodyDigest? { digest.body }

    /// 根基不穩那句要用體脂門檻，男女不同。規則引擎那邊性別可以是空的，空的就不寫那句。
    /// 立繪不分男女（2026-12-10 起），跟性別無關。
    private var sex: Sex? { digest.sex }

    private var hero: some View {
        VStack(spacing: Metrics.captionSpacing) {
            portrait
            VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                caption
                progress
            }
            .padding(.horizontal, Metrics.captionLeading)
            .padding(.vertical, Metrics.captionPadding)
        }
        .padding(Metrics.framePadding)
        .frame(maxWidth: .infinity)
        // 陰影只掛在底色那塊圓角上。原本包住整張卡，立繪每換一格陰影就跟著重算（2026-11-26 性能審查）。
        // 立繪與字都在底色裡面，看起來一樣。不要加 .drawingGroup()：影片是 UIKit 的圖層，畫不進暫存畫布。
        .background {
            RoundedRectangle(cornerRadius: RencanLayout.heroCornerRadius)
                .fill(Color.rencan.realmBase(standing.realmIndex))
                .shadow(
                    color: Color.rencan.shadow.opacity(RencanLayout.shadowOpacity),
                    radius: RencanLayout.shadowRadius,
                    y: RencanLayout.shadowY
                )
        }
        // 先標成容器：不標的話「stele」會蓋掉裡面宗門那一行自己的 identifier（realm-sect）。
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stele")
    }

    /// 立繪要不要動。減少動態效果、低耗電、app 不在前景、跑自動測試時都放靜態圖。
    private var isAnimating: Bool {
        scenePhase == .active && !reduceMotion && !isLowPower && !UITestSupport.holdsPortraitStill
    }

    /// 現在看不看得到立繪：在境界頁、沒開表單、沒在慶祝。看不到時影片暫停在當格，
    /// 不換成靜態圖（換圖那一下從表單後面看得到）。原本切到別頁還一直在換格（2026-11-26 性能審查）。
    private var isOnScreen: Bool {
        flow.page == .realm && flow.sheet == nil && flow.celebration == nil && !flow.isTowerOpen
    }

    /// 立繪只是一張圖，點了沒有反應（2026-12-09 付費造型拿掉，原本點了開選造型頁）。
    /// 只露一條橫幅（2026-12-23）：寬跟著卡片，四周露出的底色一樣寬（2026-11-17 多米要的）；
    /// 立繪照橫幅的寬等比放大，上下多出來的裁掉。
    /// 影片與靜態圖合成一個旁白元素，唸「某某期人蔘立繪」，UI 測試也認這句。
    private var portrait: some View {
        Color.clear
            .aspectRatio(Metrics.bannerRatio, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    fullPortrait(width: proxy.size.width)
                        .offset(y: -hiddenAbove(bannerSize: proxy.size))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Metrics.portraitCornerRadius))
            // 裁掉的只是畫面，立繪被裁掉的上半段還是會接到點擊，會蓋住上面那顆分享鍵
            // （2026-12-24 檢查線：點了分享鍵沒反應）。立繪本來就點不了，整塊不接點擊。
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(standing.realm.name)期人蔘立繪")
            .accessibilityAddTraits(.isImage)
            .onChange(of: scenePhase) { _, _ in
                isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
    }

    /// 立繪上面有多高被橫幅裁掉。橫幅的正中間對著 bannerFocus 那個位置，
    /// 夾在不露出空白的範圍裡；離譜的境界序號用最後一境的位置。
    private func hiddenAbove(bannerSize: CGSize) -> CGFloat {
        let focuses = Metrics.bannerFocus
        let focus = focuses[max(0, min(focuses.count - 1, standing.realmIndex))]
        let fullHeight = bannerSize.width * Metrics.portraitRatio
        let wanted = fullHeight * focus - bannerSize.height / 2
        return max(0, min(fullHeight - bannerSize.height, wanted))
    }

    /// 整張立繪，照給的寬排成 4:5。靜態圖一直墊在底下，要動時影片疊在上面：
    /// 影片第一格就是這張圖，第一格解出來之前看到的也是它，動靜切換畫面不跳；
    /// 影片找不到或播不出來，看到的就是靜態圖。兩個疊在一起再裁，裁到的是同一段。
    private func fullPortrait(width: CGFloat) -> some View {
        Image(RencanPortrait.name(realmIndex: standing.realmIndex))
            .resizable()
            .scaledToFill()
            .frame(width: width, height: width * Metrics.portraitRatio)
            .overlay {
                if isAnimating, let videoURL {
                    PortraitVideoView(url: videoURL, isPlaying: isOnScreen)
                        .allowsHitTesting(false)
                }
            }
    }

    private var videoURL: URL? {
        RencanPortrait.videoURL(realmIndex: standing.realmIndex)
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
                sectLine
                if let bodyDigest {
                    statusLine(bodyDigest)
                }
            }
            Spacer(minLength: 0)
            seal
        }
    }

    /// 宗門身分與下一步：「內門弟子・再 8 天升真傳」（2026-12-23 從頁面頂列收進來，
    /// 晉升進度條不再單獨畫）。右邊那句是 digest.sectLineText：下一步，或回來的人看到的「都還在」。
    /// 字都是 Formulas.sectOf 算好的，這裡只排版；放不下就換行，不截字。
    /// 畫面上沒有「境界」兩個字，讀屏把這一行當頁標題，開頭先唸「境界」。
    private var sectLine: some View {
        Text(digest.sect.title + "・" + digest.sectLineText)
            .font(RencanType.footnote)
            .foregroundStyle(Color.rencan.realmSub(standing.realmIndex))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("境界。宗門身分：\(digest.sect.title)。\(digest.sectLineSpoken)")
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("realm-sect")
    }

    /// 根基那一句，只有量過體組成的人有。根基不穩時換成淺紅，前面加三角符號：
    /// app 原本的紅在深色底上看不清楚，符號是給分不出紅色的人看的。
    /// 2026-12-12 多米問修為要不要顯示：境界碑不再寫「修為 1234」這個總數（一直漲、本身看不出意義），
    /// 只留境界期別與下面的進度；修為的數字在分析頁的修為來源、天梯、突破紀錄看得到。
    private func statusLine(_ latest: BodyDigest) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.warningSpacing) {
            if isUnstable {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            Text(gateText(latest))
        }
        .font(RencanType.footnote)
        .foregroundStyle(
            isUnstable
                ? Color.rencan.realmWarning : Color.rencan.realmSub(standing.realmIndex)
        )
    }

    /// 最新那筆量測的體脂超過門檻。還沒量過不算不穩。
    private var isUnstable: Bool { bodyDigest?.isStable == false }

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

    /// 這一期的進度，接在同一張深色卡的下半部（2026-12-23，原本是另一張白卡）。
    private var progress: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            if let gap = realm.gap {
                // 字放大到一行放不下時，「走了幾成」換到下一行。
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        nextLabel(gap)
                        Spacer()
                        walkedLabel
                    }
                    VStack(alignment: .leading, spacing: Metrics.nameSpacing) {
                        nextLabel(gap)
                        walkedLabel
                    }
                }
            } else {
                // 沒有下一期就是最高的那一期，名字照規則引擎給的寫。
                Text("已達" + standing.label)
                    .font(RencanType.headline)
                    .foregroundStyle(Color.rencan.realmName)
            }
            stageBars
            if let gateNote {
                Text(gateNote)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.realmWarning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// 「離元嬰初期」
    private func nextLabel(_ gap: StageGap) -> some View {
        Text("離" + gap.nextLabel)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.realmSub(standing.realmIndex))
    }

    /// 2026-12-12 不寫還差幾修為，改寫這一期走了幾成（跟下面的進度條同一個數）。
    private var walkedLabel: some View {
        Text("走了 " + Formulas.fmt(realm.stagePercent, digits: 0) + "%")
            .font(RencanType.headline)
            .foregroundStyle(Color.rencan.realmName)
    }

    /// 根基不穩時最下面那一行：體脂要降到哪裡、還差多少。根基沒問題、還沒量過都是 nil。
    private var gateNote: String? {
        guard let bodyDigest, let sex, case .unstable(let overBy) = bodyDigest.gate else {
            return nil
        }
        let limit = Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
        let over = Formulas.fmt(overBy, digits: 1)
        return "體脂降到 \(limit)% 以下，體魄才算進修為，還差 \(over)%"
    }

    /// 初期、中期、後期三格：過了的填滿，現在這一期照比例，還沒到的空著。
    /// 現在是哪一期寫在上面境界名旁邊，條下面不再各寫一次（2026-12-23）。
    private var stageBars: some View {
        HStack(spacing: RencanLayout.barGap) {
            ForEach(Tables.stages.indices, id: \.self) { index in
                stageBar(percent: percent(ofStage: index))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(progressLabel)
    }

    /// 一格進度條。深色卡深淺色模式長一樣，共用的 ProgressBar 底色會跟著模式換，所以這裡自己畫。
    private func stageBar(percent: Double) -> some View {
        let fraction = max(0, min(Metrics.fullPercent, percent)) / Metrics.fullPercent
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.rencan.realmName.opacity(Metrics.trackOpacity))
                Capsule()
                    .fill(Color.rencan.realmName.opacity(isUnstable ? Metrics.mutedOpacity : 1))
                    .frame(width: proxy.size.width * CGFloat(fraction))
            }
        }
        .frame(height: RencanLayout.barHeight)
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
