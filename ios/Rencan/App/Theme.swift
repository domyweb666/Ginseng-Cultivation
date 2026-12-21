import RencanCore
import SwiftUI

/// 設計代號的唯一取用處（.vibe/架構藍圖.md 第六節）。2026-11-15 起照 domy-design 金棕主題。
/// 顏色住在 Resources/Assets.xcassets/Colors 的顏色集，由 .vibe/tools/domy_colors.mjs 從
/// domy-design 的 tokens.json 產生，深淺色由系統切換；
/// 畫面檔只准寫 Color.rencan.xxx，不准出現色碼（pre-commit hook 與 SwiftLint 會擋）。
struct RencanPalette {
    /// 頁底（暖米白／暖黑）
    let canvas = Color("Canvas")
    /// 卡片、分組底
    let surface = Color("Surface")
    /// 次要按鈕、分段控制底
    let surfaceMuted = Color("SurfaceMuted")
    let separator = Color("Separator")
    let fieldBorder = Color("FieldBorder")
    let textPrimary = Color("TextPrimary")
    let textSecondary = Color("TextSecondary")
    /// 只給裝飾（頁點未選），不准拿來寫字：對比不夠
    let textTertiary = Color("TextTertiary")
    /// 刪除、根基不穩
    let destructive = Color("Destructive")
    let destructiveSoft = Color("DestructiveSoft")
    /// 卡片陰影，透明度在 RencanLayout.shadowOpacity
    let shadow = Color("Shadow")
    /// 產品色：主按鈕底、進度條、選中
    let accent = Color("Accent")
    let onAccent = Color("OnAccent")
    /// 產品色的字：境界名、標題、文字按鈕
    let strong = Color("Strong")
    /// 標籤底、進度條底
    let soft = Color("Soft")
    /// 統計格、立繪底
    let tint = Color("Tint")
    /// 慶祝畫面的亮金
    let bright = Color("Bright")
    let onBright = Color("OnBright")

    // 粒子自己的顏色，深淺色同一個值，不跟主題換（.vibe/tools/domy_colors.mjs 的 fixed）。
    /// 慶祝粒子的翠綠（網頁版粒子是金 2/3、翠 1/3）
    let sparkJade = Color("SparkJade")

    // 境界碑深色卡自己的顏色，深淺色同一個值（同一支工具的 fixed）。
    /// 深色卡上的境界名與期別
    let realmName = Color("RealmName")
    /// 深色卡上根基不穩那一行；在每個底色上的對比都有 4.5 以上
    let realmWarning = Color("RealmWarning")
    /// 紅印章，和印章上的字
    let seal = Color("Seal")
    let onSeal = Color("OnSeal")

    /// 深色卡的底色，一境一個。色票還是舊的七格，哪一境用哪一格看 realmSlot。
    func realmBase(_ realmIndex: Int) -> Color {
        Color("RealmBase" + String(RencanPalette.realmSlot(realmIndex)))
    }

    /// 深色卡上修為那一行小字，一境一個。
    func realmSub(_ realmIndex: Int) -> Color {
        Color("RealmSub" + String(RencanPalette.realmSlot(realmIndex)))
    }

    // 修煉卡（分享出去的圖）自己的顏色，深淺色同一個值：存下來的圖不管手機開不開深色都長一樣。
    // 外框用該境界的 realmSub 與 realmBase 漸層，不另外加色。
    /// 卡面的米白底
    let cardBase = Color("CardBase")
    /// 宗門身分那一條的深棕底，也是功法名、數字說明的字色
    let cardBand = Color("CardBand")
    /// 深棕條上的字
    let onCardBand = Color("OnCardBand")
    /// 境界名、期別、app 名的金棕
    let cardTitle = Color("CardTitle")
    /// 道號、數字的深色字
    let cardText = Color("CardText")
    /// 「道號」小字、日期這類灰字
    let cardMuted = Color("CardMuted")
    /// 三格數字的底
    let cardStat = Color("CardStat")
    /// 六門功法格子的底
    let cardMove = Color("CardMove")

    /// 色票是舊七境時配的七格（RealmBase0–6、RealmSub0–6），第 0 格是舊的雜役服、現在用不到。
    /// 六境用第 1 到第 6 格；2026-12-10 立繪換成人蔘精時色票沒重配，對應照舊。
    private static let firstRealmSlot = 1
    private static let lastRealmSlot = 6

    /// 大境界序號換成顏色集的第幾格：序號加一，離譜的序號夾在第 1 到第 6 格，免得取到不存在的顏色集。
    private static func realmSlot(_ realmIndex: Int) -> Int {
        max(firstRealmSlot, min(lastRealmSlot, realmIndex + 1))
    }
}

extension Color {
    static let rencan = RencanPalette()
}

/// 字體只從這裡取。內文用系統字（domy 字級），跟著系統文字大小縮放。
/// 境界名、功法名、頁標題用 LXGW 文楷 TC（OFL 授權），檔案在 Resources/Fonts，Info.plist 的 UIAppFonts 已登記。
enum RencanType {
    /// PostScript 名稱要跟 ttf 內的 name table 一字不差；寫錯會靜默退回系統字，所以只放這一處。
    private static let displayFontName = "LXGWWenKaiTC-Regular"

    /// 側頁大標題（設定、分析）
    static var pageTitle: Font { display(34, relativeTo: .largeTitle) }
    /// 境界頁頂端的小標題
    static var realmHeader: Font { display(22, relativeTo: .title2) }
    /// 境界名（金丹），深色卡上立繪下面那一行
    static var realmName: Font { display(32, relativeTo: .title) }
    /// 功法名、宗門身分這類行內修仙名詞
    static var term: Font { display(20, relativeTo: .title3) }

    /// 期別（後期），跟在境界名後面
    static var realmStage: Font { display(20, relativeTo: .title3) }
    /// 紅印章上的字。印章是固定大小的方塊，字不跟著系統文字大小放大。
    static var seal: Font { .custom(displayFontName, fixedSize: 22) }
    /// 清單列裡的功法名
    static var termBody: Font { display(17, relativeTo: .body) }
    /// 功法雷達軸端的功法名：十二根軸都要寫，字小一點圖才放得大。
    /// 雷達圖要用同一個數字算版面（MoveRadar 的 @ScaledMetric），所以字級另外給名字。
    static let radarLabelSize: CGFloat = 13

    /// 修煉卡上的字。卡是要存成 1080×1920 的圖，排版固定，字不跟著系統文字大小變。
    static func cardDisplay(_ size: CGFloat) -> Font { .custom(displayFontName, fixedSize: size) }
    static func cardText(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static var radarLabel: Font { display(radarLabelSize, relativeTo: .footnote) }
    /// 宗門卡上的大身分
    static var sectTitle: Font { display(30, relativeTo: .title) }
    /// 慶祝畫面的大字與旁邊的期別
    static var celebrationTitle: Font { display(64, relativeTo: .largeTitle) }
    static var celebrationStage: Font { display(32, relativeTo: .title) }

    /// 表單上的大數字（重量、身高）
    static let bigNumber = Font.system(.largeTitle).weight(.bold).monospacedDigit()
    /// 表單上中等的數字（次數、組數）
    static let mediumNumber = Font.system(.title).weight(.bold).monospacedDigit()
    /// 統計格的數字
    static let statNumber = Font.system(.title2).weight(.bold)
    static let title2 = Font.system(.title2).weight(.semibold)
    static let title3 = Font.system(.title3).weight(.semibold)
    static let headline = Font.system(.headline)
    static let callout = Font.system(.callout).weight(.semibold)
    static let body = Font.system(.body)
    static let subheadline = Font.system(.subheadline)
    static let footnote = Font.system(.footnote)
    static let caption = Font.system(.caption).weight(.medium)
    /// 底部分頁列的圖示
    static let tabIcon = Font.system(.title3)

    private static func display(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(displayFontName, size: size, relativeTo: style)
    }
}

/// 版面常數，數值照 domy-design 的 space／radius／size。
enum RencanLayout {
    /// 頁面左右邊距
    static let screenMargin: CGFloat = 20
    /// 區塊之間
    static let sectionSpacing: CGFloat = 20
    /// 區塊標題與卡片、卡片內元素之間
    static let itemSpacing: CGFloat = 8
    /// 卡片內距
    static let cardPadding: CGFloat = 20
    static let cardCornerRadius: CGFloat = 20
    /// 境界碑這種主角卡
    static let heroCornerRadius: CGFloat = 24
    static let buttonCornerRadius: CGFloat = 16
    static let portraitCornerRadius: CGFloat = 16
    /// 圖示按鈕的點擊範圍，照 iOS 的 44pt 下限。
    static let tapTarget: CGFloat = 44
    /// 設定、分析的大標題上面留這麼多，標題才會落在 iOS 原生大標題的位置（上面先讓出一條標題列）。
    /// 2026-11-18 多米說兩頁標題太貼頂，要像系統設定那樣。
    static let pageTitleTopInset: CGFloat = 44
    static let buttonHeight: CGFloat = 52
    /// 立繪框都是 4:5，跟圖一樣（人蔘精是 1008×1260 的繪畫風，2026-12-10 換掉像素圖）。
    /// 圖比框大，系統平滑縮小，不必再對整數倍；大的 336×420 在三倍螢幕上剛好一個像素對一個像素。
    static let portraitSize = CGSize(width: 168, height: 210)
    static let largePortraitSize = CGSize(width: 336, height: 420)
    /// 卡片陰影（domy elevation 1）
    static let shadowRadius: CGFloat = 9
    static let shadowY: CGFloat = 4
    static let shadowOpacity: Double = 0.06
    /// 浮在內容上面的分頁列的陰影
    static let floatingShadowRadius: CGFloat = 12
    static let floatingShadowY: CGFloat = 6
    static let floatingShadowOpacity: Double = 0.22
    /// 慶祝畫面淡入淡出的秒數
    static let fadeSeconds: Double = 0.25
    /// 列的最小高度（設定列、清單列）
    static let rowHeight: CGFloat = 52
    /// 小標籤（等級、根基）的左右內距與上下內距
    static let chipHorizontalPadding: CGFloat = 10
    static let chipVerticalPadding: CGFloat = 4
    /// 進度條的粗細與分段之間的縫
    static let barHeight: CGFloat = 8
    static let barGap: CGFloat = 4
    /// 圓形加減鈕
    static let stepperSize: CGFloat = 44
    /// 表單裡小一號的圓角（輸入框、分段按鈕）
    static let fieldCornerRadius: CGFloat = 12
    /// 統計格與提示框的內距
    static let panelPadding: CGFloat = 14
    /// 元素之間中等的間距
    static let groupSpacing: CGFloat = 12
    /// 來源列左邊的小圓圖示
    static let sourceIconSize: CGFloat = 36
    /// 字太長時最多縮到幾成
    static let minimumTextScale: CGFloat = 0.7
    /// 次要按鈕的高度
    static let secondaryButtonHeight: CGFloat = 48
    /// 分段控制：高度照 iOS 的 44pt 下限，選中那格的白底比外框四邊各縮 3
    static let segmentHeight: CGFloat = 44
    static let segmentInset: CGFloat = 3
    static let segmentShadowRadius: CGFloat = 3
    static let segmentShadowY: CGFloat = 1
    /// 分段控制離它切換的內容多遠（同一張表單裡）
    static let segmentGap: CGFloat = 16
    /// 記一筆表單上功法格子的高度
    static let moveButtonHeight: CGFloat = 56
    /// 量體組成表單：數字欄的寬與高、單位的寬、一列的高
    static let numberFieldWidth: CGFloat = 88
    static let numberFieldHeight: CGFloat = 40
    static let unitWidth: CGFloat = 36
    static let formRowHeight: CGFloat = 56
}

/// 立繪的資源名稱：六境一套人蔘精，2026-12-10 起不分男女（.vibe/女性版規則.md 第五節）。
/// 序號照境界：0 築基、1 金丹、2 元嬰、3 化神、4 渡劫、5 飛升。
/// 靜態圖是 Assets 的 Portraits/realm0–realm5；會動的是 Resources/Portraits/realm0–realm5.mp4，
/// 一支剛好一輪、循環播。靜態圖就是同一支影片的第 0 格，動靜切換時畫面不會跳。
/// 宗門晉升沒有另外的長老圖，用使用者現在境界那張。
enum RencanPortrait {
    /// 還沒有境界時（空狀態、第一次打開）用築基那張
    static let firstRealm = 0
    /// 最後一境（飛升）。圖只畫到這一境，超出去會取到不存在的資源。
    static let lastRealm = 5
    private static let videoExtension = "mp4"

    /// 某個大境界的立繪名（靜態圖與影片同名）。realmIndex 給 nil 是還沒有境界；離譜的序號夾在六境裡。
    static func name(realmIndex: Int?) -> String {
        let index = max(firstRealm, min(lastRealm, realmIndex ?? firstRealm))
        return "realm" + String(index)
    }

    /// 某個大境界的循環影片。找不到回 nil，畫面照舊放靜態圖，不讓少一支影片弄掛整頁；
    /// 真的少了，UI 測試「境界碑的立繪隔三秒換了格」會紅。
    static func videoURL(realmIndex: Int) -> URL? {
        Bundle.main.url(forResource: name(realmIndex: realmIndex), withExtension: videoExtension)
    }
}

// MARK: 成就（2026-12-10 加在檔尾）

extension RencanPalette {
    // 成就頁、詳情、橫幅的深色底（2026-12-13 照豆鍵的成就畫面：深色底、奶油字、金色）。
    // 深淺色同一個值；豆鍵是深綠，這裡換成人蔘修煉的深棕。金色用慶祝畫面的亮金（bright／onBright）。
    /// 深棕漸層的上、下
    var achievementTop: Color { Color("AchievementTop") }
    var achievementBottom: Color { Color("AchievementBottom") }
    var achievementBackground: LinearGradient {
        LinearGradient(
            colors: [achievementTop, achievementBottom], startPoint: .top, endPoint: .bottom
        )
    }
    /// 深色底上的奶油色字；次要、裝飾用同一色調淡
    var achievementCream: Color { Color("AchievementCream") }
    var achievementCreamSecondary: Color { achievementCream.opacity(0.66) }
    var achievementCreamTertiary: Color { achievementCream.opacity(0.44) }
    /// 深色底上的格子、分隔線、進度環的底
    var achievementCard: Color { achievementCream.opacity(0.08) }
    var achievementSeparator: Color { achievementCream.opacity(0.14) }
    var achievementRingTrack: Color { achievementCream.opacity(0.18) }

    /// 成就五類的主題色，印章的底色。深淺色同一個值，白字在上面的對比都在 4.5 以上。
    /// 修煉用紅印章、境界與宗門用修煉卡的深棕；功法、體魄、秘密三個是另外加的顏色集，
    /// 色碼照舊境界色票的橄欖綠、靛藍、灰紫，另外取名是因為那套色票之後會跟著新立繪換。
    func achievement(_ category: AchievementCategory) -> Color {
        switch category {
        case .training:
            return seal
        case .gong:
            return Color("AchievementGong")
        case .physique:
            return Color("AchievementBody")
        case .realm:
            return cardBand
        case .secret:
            return Color("AchievementSecret")
        }
    }
}

extension RencanType {
    /// 成就印章上的字。印章照格子大小畫，字也照印章大小給，不跟著系統文字大小放大。
    static func achievementGlyph(_ size: CGFloat) -> Font {
        .custom(displayFontName, fixedSize: size)
    }
}

// MARK: 妖怪廚房戰場（2026-12-22 加在檔尾）

extension RencanPalette {
    // 戰場上自己的顏色，深淺色同一個值（.vibe/tools/domy_colors.mjs 的 fixed）。
    /// 膠囊、血條底的深棕；背景頂上壓的那層也用它
    var towerPlate: Color { Color("TowerPlate") }
    /// 傷害數字、特效的描邊
    var towerOutline: Color { Color("TowerOutline") }
    var towerHealthTop: Color { Color("TowerHealthTop") }
    var towerHealthBottom: Color { Color("TowerHealthBottom") }
    /// 招式傷害的金色數字
    var towerCrit: Color { Color("TowerCrit") }
    var towerStoneLight: Color { Color("TowerStoneLight") }
    var towerStoneDark: Color { Color("TowerStoneDark") }
    /// 關主登場的木牌
    var towerSign: Color { Color("TowerSign") }
    var towerSignEdge: Color { Color("TowerSignEdge") }
    /// 戰場上的白字
    var towerInk: Color { Color("TowerSteam") }
    var towerSkillLocked: Color { Color("TowerSkillLocked") }

    /// 四招的底色。
    func towerSkill(_ group: MoveGroup) -> Color {
        switch group {
        case .legs:
            return Color("TowerSkillLegs")
        case .push:
            return Color("TowerSkillPush")
        case .pull:
            return Color("TowerSkillPull")
        case .home:
            return Color("TowerSkillHome")
        }
    }

    /// 四招特效的主色：地刺、手掌、弧線、星星。
    func towerEffect(_ group: MoveGroup) -> Color {
        switch group {
        case .legs:
            return Color("TowerSpike")
        case .push:
            return Color("TowerPalm")
        case .pull:
            return Color("TowerWave")
        case .home:
            return Color("TowerStar")
        }
    }

    /// 某一區背景的某個色調：WallTop、WallBottom、Beam、Prop、PropDark、FloorTop、FloorBottom、FloorLine。
    func towerZone(_ zone: Int, _ tone: String) -> Color {
        Color("TowerZone" + String(zone + 1) + tone)
    }
}

extension RencanType {
    /// 戰場頂上的「灶台 3 層」
    static var towerPlace: Font { display(20, relativeTo: .title3) }
    /// 招式圓鈕上的一個字。圓鈕是固定大小，字不跟著放大。
    static func towerGlyph(_ size: CGFloat) -> Font { .custom(displayFontName, fixedSize: size) }
    /// 跳出來的傷害數字，固定大小
    static func towerDamage(_ size: CGFloat) -> Font { .system(size: size, weight: .black) }
    /// 「每秒打掉 1,240」的大數字
    static let towerPerSecond = Font.system(.largeTitle).weight(.heavy).monospacedDigit()
}
