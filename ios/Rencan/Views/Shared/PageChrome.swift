import SwiftUI

// 三頁共用的按鈕樣式（畫布 https://claude.ai/artifact/R99HXs3rb9xRRaKEZNUZg2）。

/// 主按鈕：產品色實心，一個畫面最多一顆。
struct RencanPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RencanType.headline)
            .foregroundStyle(Color.rencan.onAccent)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.buttonHeight)
            .background(
                Color.rencan.accent,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// 次要按鈕：淺灰底，一個畫面可以有幾顆。
struct RencanSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RencanType.headline)
            .foregroundStyle(Color.rencan.textPrimary)
            .frame(maxWidth: .infinity, minHeight: RencanLayout.secondaryButtonHeight)
            .background(
                Color.rencan.surfaceMuted,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// 底部分頁列：浮在底部的半透明膠囊，由左到右是境界、園子、加號、分析、設定
/// （2026-12-23 介面重排：每天會開的排左邊，偶爾才看的排右邊；園子從全螢幕蓋版改成真的一頁，
/// 週報那一格與園子開關都拿掉了。中間的加號就是記一筆修煉，2026-12-15 多米定）。
/// 選中那格墊一塊淺灰、字變產品色，四格都一樣。
/// 樣子照 iOS 26 原生的浮動分頁列（2026-11-18 為了能左右滑改成自己畫，見 PagesView）。
struct RencanTabBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let page: RencanPage
    /// 土裡有可以拔的：園子那格的圖示右上角掛一個小紅點
    let hasRipe: Bool
    /// 有拿到還沒看過的成就：分析那格掛小紅點（成就在分析頁的第四張卡）
    let hasNewAchievement: Bool
    /// 點了中間的加號
    let onLog: () -> Void
    /// 點了其中一格。換不換頁由外面決定：園子的進度讀不出來要先問，已經在分析頁再點一次是回第一層
    let onSelect: (RencanPage) -> Void

    /// 一格的寬高、膠囊的內距。四格加中間的加號共 336 寬，最窄的手機（375）左右還各剩 19。
    private static let itemWidth: CGFloat = 64
    private static let itemHeight: CGFloat = 54
    private static let barPadding: CGFloat = 4
    /// 圖示與字之間
    private static let iconLabelSpacing: CGFloat = 2
    /// 有 Home 條的手機，分頁列往下沉進底部留白多少（原生的分頁列也沉在那裡）
    private static let sinkIntoSafeArea: CGFloat = 14
    /// 沒有 Home 條的手機（底部不留白），分頁列離螢幕底至少這麼遠
    private static let minimumBottomGap: CGFloat = 8
    /// 分頁列上面再空一點，內容的最後一行才不會貼著它
    private static let topGap: CGFloat = 8
    private static let barHeight = itemHeight + barPadding * 2
    /// 小紅點（新成就、可以拔了）的直徑，與它往圖示右上角挪多少
    private static let badgeSize: CGFloat = 8
    private static let badgeOffset = CGSize(width: 4, height: -2)
    /// 分析、設定前面各隔了幾格（加號不算）、中間留給加號多寬
    private static let slotsBeforeAnalysis: CGFloat = 2
    private static let slotsBeforeSettings: CGFloat = 3
    private static let plusSlotWidth: CGFloat = 72
    /// 加號那顆圓的直徑（主要動作 60）、外面那圈白邊多粗、圓的下緣離分頁列的下緣多遠
    private static let plusSize: CGFloat = 60
    private static let plusRing: CGFloat = 4
    private static let plusBottomInset: CGFloat = 14
    /// 加號連白邊比分頁列的上緣高出多少
    private static let plusRise = plusSize + plusRing + plusBottomInset - barHeight
    private static let newAchievementSpoken = "有新成就"

    /// 分頁列從底部留白的上緣往下移多少（負的是往上）。翻頁的 TabView 裡 ignoresSafeArea 不生效
    /// （2026-11-18 檢查線截圖：分頁列停在留白上面，蓋到「記一筆修煉」），所以用位移。
    static func sink(safeAreaBottom: CGFloat) -> CGFloat {
        min(sinkIntoSafeArea, safeAreaBottom - minimumBottomGap)
    }

    /// 每一頁的底部要讓出多高（從底部留白的上緣算起）。加號高出分頁列的那一截也算進去，
    /// 小提示才不會壓在加號上。
    static func clearance(safeAreaBottom: CGFloat) -> CGFloat {
        barHeight + plusRise + topGap - sink(safeAreaBottom: safeAreaBottom)
    }

    var body: some View {
        HStack(spacing: 0) {
            item(.realm, title: "境界", symbol: "mountain.2")
            item(.garden, title: TowerText.title, symbol: "leaf", identifier: "tab-garden")
            Color.clear
                .frame(width: Self.plusSlotWidth, height: Self.itemHeight)
                .accessibilityHidden(true)
            item(.analysis, title: "分析", symbol: "chart.xyaxis.line")
            item(.settings, title: "設定", symbol: "gearshape")
        }
        .background(alignment: .leading) { thumb }
        .animation(slide, value: page)
        .padding(Self.barPadding)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.rencan.separator))
        .shadow(
            color: Color.rencan.shadow.opacity(RencanLayout.floatingShadowOpacity),
            radius: RencanLayout.floatingShadowRadius,
            y: RencanLayout.floatingShadowY
        )
        .overlay(alignment: .bottom) {
            plusButton
        }
        // 原生的分頁列不跟著字級放大；放大了圖示與字會疊在一起、撐出膠囊（加號一起）
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    /// 選中那格的淺灰底。四格共用一塊、墊在字的後面，點的和左右滑的都會滑過去；
    /// 分析與設定在加號右邊，要多跳過加號那一格。
    private var thumb: some View {
        Capsule()
            .fill(Color.rencan.surfaceMuted)
            .frame(width: Self.itemWidth, height: Self.itemHeight)
            .offset(x: thumbOffset)
    }

    private var thumbOffset: CGFloat {
        switch page {
        case .realm:
            return 0
        case .garden:
            return Self.itemWidth
        case .analysis:
            return Self.itemWidth * Self.slotsBeforeAnalysis + Self.plusSlotWidth
        case .settings:
            return Self.itemWidth * Self.slotsBeforeSettings + Self.plusSlotWidth
        }
    }

    /// 開了減少動態效果就直接換。
    private var slide: Animation? {
        reduceMotion ? nil : .easeInOut(duration: RencanLayout.fadeSeconds)
    }

    /// 中間的加號：產品色實心圓，比分頁列高出一截，外面一圈白邊把它跟分頁列分開。
    /// 點了開記一筆修煉（整個 app 的核心動作，哪一頁都按得到）。
    /// 點擊範圍是中間那一整格的方塊（72 寬，從圓的上緣到分頁列下緣），不是圓：圓以外的四個角與
    /// 圓下面那一小條原本沒有人接，離園子那格只有 2 點，點到那裡會被旁邊的格子撿走
    /// （2026-12-23 檢查線：點加號有時換到園子頁）。
    private var plusButton: some View {
        Button(action: onLog) {
            Image(systemName: "plus")
                .font(RencanType.title2)
                .foregroundStyle(Color.rencan.onAccent)
                .frame(width: Self.plusSize, height: Self.plusSize)
                .background(Color.rencan.accent, in: Circle())
                .padding(Self.plusRing)
                .background(Color.rencan.surface, in: Circle())
                .padding(.bottom, Self.plusBottomInset - Self.plusRing)
                .frame(width: Self.plusSlotWidth)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("記一筆修煉")
        .accessibilityIdentifier("log-plus")
    }

    /// 一格。識別碼預設是「tab-」加標題；園子那格從全螢幕時期就叫 tab-garden，沿用。
    private func item(
        _ target: RencanPage, title: String, symbol: String, identifier: String? = nil
    ) -> some View {
        let isSelected = page == target
        let badge = badgeSpoken(target)
        return Button {
            withAnimation(slide) {
                onSelect(target)
            }
        } label: {
            itemLabel(title, symbol: symbol, isSelected: isSelected, hasBadge: badge != nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(badge ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier ?? "tab-\(title)")
    }

    /// 這一格掛著小紅點時旁白多唸的那一句；沒掛是 nil。
    private func badgeSpoken(_ target: RencanPage) -> String? {
        switch target {
        case .garden:
            return hasRipe ? TowerText.hasRipeSpoken : nil
        case .analysis:
            return hasNewAchievement ? Self.newAchievementSpoken : nil
        case .realm, .settings:
            return nil
        }
    }

    private func itemLabel(
        _ title: String, symbol: String, isSelected: Bool, hasBadge: Bool
    ) -> some View {
        VStack(spacing: Self.iconLabelSpacing) {
            Image(systemName: symbol)
                .symbolVariant(.fill)
                .font(RencanType.tabIcon)
                .overlay(alignment: .topTrailing) {
                    if hasBadge {
                        Circle()
                            .fill(Color.rencan.destructive)
                            .frame(width: Self.badgeSize, height: Self.badgeSize)
                            .offset(Self.badgeOffset)
                    }
                }
            Text(title)
                .font(RencanType.caption)
                .lineLimit(1)
                .minimumScaleFactor(RencanLayout.minimumTextScale)
        }
        .foregroundStyle(isSelected ? Color.rencan.accent : Color.rencan.textPrimary)
        .frame(width: Self.itemWidth, height: Self.itemHeight)
        .contentShape(Capsule())
    }
}

extension View {
    /// 白卡：分組內容放這裡，相關的列放同一張，不要每列各包一張。
    /// 上下內距預設跟左右一樣；只有一行字的小卡用小一點的。
    /// 左右內距預設 20；境界碑下面的白卡用 16（2026-12-09 改版 A）。
    func rencanCard(
        cornerRadius: CGFloat = RencanLayout.cardCornerRadius,
        verticalPadding: CGFloat = RencanLayout.cardPadding,
        horizontalPadding: CGFloat = RencanLayout.cardPadding
    ) -> some View {
        padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.rencan.surface, in: RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(
                color: Color.rencan.shadow.opacity(RencanLayout.shadowOpacity),
                radius: RencanLayout.shadowRadius,
                y: RencanLayout.shadowY
            )
    }
}
