import RencanCore
import SwiftUI

/// 境界碑自己的版面數值。排法照設計畫布「C 出血到邊，字在圖下」
/// （.uiux/境界頁調整/立繪滿版-2026-12-24）；印章與進度條的大小是原本的，沒有跟著畫布改。
private enum Metrics {
    /// 立繪下面那一塊字只有下面兩個角是圓的
    static let captionCornerRadius: CGFloat = 28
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
    /// 三期進度條：還沒走到的那段是境界名的顏色調淡；根基不穩時走過的那段也調淡
    static let trackOpacity: Double = 0.25
    static let mutedOpacity: Double = 0.55
    static let fullPercent: Double = 100
}

/// 境界碑：一塊深色的底（2026-12-23 多米定案介面重排，原本下面還有一張白卡）。
/// 立繪當主角，整張 4:5 不裁，寬貼齊螢幕左右邊、上緣伸到狀態列底下（2026-12-24 多米選的排法 C，
/// 原本只露一條橫幅）；緊接在下面是境界與期別、紅印章，一行宗門身分（原本在頁面頂列）、一行根基，
/// 再下面是這一期的進度：離下一期、走了幾成、三期進度條。
/// 底色跟著境界換，深淺色模式長一樣，所以上面的字與進度條都用境界碑自己的顏色。
/// 境界看修為（2026-12-09，.vibe/修為制規則.md）：記過一筆修煉就有境界，還沒量過體組成時沒有根基那一句。
/// 體脂超過門檻時標「根基不穩」，最下面多一行說明；境界與進度照常，只是那次量測不算進體魄。
struct SteleView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let realm: RealmDigest
    /// 宗門身分、最新一筆量測、性別都從這裡拿。
    let digest: Digest
    /// 狀態列下緣在境界頁捲動區（RealmScroll.space）裡的 y。立繪下緣捲到這條線附近時要回報。
    var coverLine: CGFloat = 0
    /// 立繪讓出狀態列幾成：0 還蓋在狀態列底下，1 下緣已經捲過這條線。值變了才叫，
    /// 境界頁拿它決定狀態列底下那條底色多不透明。
    var onCoverChange: (Double) -> Void = { _ in }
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
        VStack(spacing: 0) {
            portrait
            VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                caption
                progress
            }
            .padding(.top, RencanLayout.groupSpacing)
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.bottom, RencanLayout.cardPadding)
        }
        .frame(maxWidth: .infinity)
        // 陰影只掛在底色那一塊上。原本包住整張卡，立繪每換一格陰影就跟著重算（2026-11-26 性能審查）。
        // 立繪與字都在底色裡面，看起來一樣。不要加 .drawingGroup()：影片是 UIKit 的圖層，畫不進暫存畫布。
        .background {
            UnevenRoundedRectangle(
                bottomLeadingRadius: Metrics.captionCornerRadius,
                bottomTrailingRadius: Metrics.captionCornerRadius
            )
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
    /// 整張不裁（2026-12-24 排法 C）：寬跟著境界碑撐到螢幕左右邊，高照原圖的 4:5 跟著算，沒有圓角。
    /// 靜態圖一直墊在底下，要動時影片疊在上面：影片第一格就是這張圖，第一格解出來之前看到的也是它，
    /// 動靜切換畫面不跳；影片找不到或播不出來，看到的就是靜態圖。影片跟靜態圖一樣大，也是整張。
    /// 影片與靜態圖合成一個旁白元素，唸「某某期人蔘立繪」，UI 測試也認這句。
    /// 最後量立繪下緣離狀態列下緣多近，換算成 0 到 1 再回報：大半段捲動算出來都是 0 或 1，
    /// 值沒變就不叫，境界頁不會每捲一格重畫一次。
    private var portrait: some View {
        let line = coverLine
        return Image(RencanPortrait.name(realmIndex: standing.realmIndex))
            .resizable()
            .scaledToFit()
            .overlay {
                if isAnimating, let videoURL {
                    PortraitVideoView(url: videoURL, isPlaying: isOnScreen)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(standing.realm.name)期人蔘精的圖")
            .accessibilityAddTraits(.isImage)
            .onChange(of: scenePhase) { _, _ in
                isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .onGeometryChange(for: Double.self) { proxy in
                let gap = proxy.frame(in: .named(RealmScroll.space)).maxY - line
                return min(max(1 - Double(gap / RealmScroll.fadeDistance), 0), 1)
            } action: { cover in
                onCoverChange(cover)
            }
    }

    private var videoURL: URL? {
        RencanPortrait.videoURL(realmIndex: standing.realmIndex)
    }

    private var caption: some View {
        HStack(alignment: .center, spacing: RencanLayout.groupSpacing) {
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

    /// 這一期的進度，接在同一塊深色底的下半部（2026-12-23，原本是另一張白卡）。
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
                Text("到了" + standing.label)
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

    /// 一格進度條。境界碑深淺色模式長一樣，共用的 ProgressBar 底色會跟著模式換，所以這裡自己畫。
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
