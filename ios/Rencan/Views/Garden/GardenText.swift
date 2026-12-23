import Foundation
import RencanCore
import SwiftUI

/// 名字那一塊的版面常數。描邊是同一行字往一圈方向各墊一次。
private enum Metrics {
    static let nameSize: CGFloat = 46
    static let nameMinimumScale: CGFloat = 0.5
    static let outlineWidth: CGFloat = 3.5
    static let outlineSteps = 12
}

/// 園子畫面上的字（2026-12-23）。語氣照打關主那頁：白話、不用驚嘆號、不催人回來，也不解釋規則。
/// 名字、第幾種土、拔到幾種都是 RencanCore 算的，這裡只把結果組成句子。
enum GardenText {
    static let title = "園子"
    static let back = "返回"
    static let close = "關閉"
    static let logButton = "記修煉"
    static let hero = "人蔘精"

    // MARK: 園子

    /// 「拔到 9 種」
    static func found(_ count: Int) -> String {
        "拔到 \(count) 種"
    }

    static func foundSpoken(_ count: Int) -> String {
        found(count) + "，打開圖鑑"
    }

    /// 最下面那一行。土裡有一隻就寫什麼時候能拔；空的就寫關主怕哪一排，下次練什麼有個方向。
    static func yardTip(bed: GardenBed?, today: String, progress: TowerProgress) -> String {
        if let bed {
            return waiting(bed, today: today)
        }
        guard !progress.picked.isEmpty else { return "練完睡一晚，隔天早上來拔" }
        // 拔一隻換一句：這次寫哪一種快滿一百年，下次寫關主怕哪一排
        let isGoalTurn = !progress.picked.count.isMultiple(of: 2)
        if isGoalTurn, let goal = GardenEngine.nextGoal(progress) {
            return goalTip(goal)
        }
        let weakness = progress.bossWeakness.rawValue
        return TowerText.bossName(progress) + "怕" + weakness + "，練" + weakness + "一發抵兩發"
    }

    /// 「大腿蔘再 20 年就滿 300 年，練腿」
    private static func goalTip(_ goal: GardenGoal) -> String {
        let finish = "再 \(goal.yearsLeft) 年就滿 \(goal.century) 年，練"
        return goal.kind.name + finish + goal.kind.group.rawValue
    }

    /// 「明天早上 5 點以後來拔」。過了半夜、還沒 5 點時，昨天那一塊今天早上就能拔。
    static func waiting(_ bed: GardenBed, today: String) -> String {
        let morning = "早上 \(GardenTables.ripeHour) 點以後來拔"
        return bed.day == today ? "明天" + morning : morning
    }

    /// 「打關主 3 發」
    static func fight(_ charges: Int) -> String {
        "打關主 \(charges) 發"
    }

    static func fightSpoken(_ charges: Int) -> String {
        "打關主，還有 \(charges) 發大招"
    }

    static let bedSpoken = "土裡有一隻在睡，打開來看"

    // MARK: 晚上

    static let changeSoil = "換一塊土"
    static let backToYard = "回園子"
    static let goPull = "去拔一隻"

    /// 「睡在鐵鍋土」
    static func sleepingIn(_ soil: GardenSoil) -> String {
        "睡在" + soil.name
    }

    // MARK: 早上

    static let pullSpoken = "土裡的小人蔘，往上拔"
    static let keep = "放進園子"
    static let dragHint = "按住葉子，手指往上拉"

    /// 拔到第幾下寫什麼。remaining 是含這一塊還有幾塊能拔。
    static func pullTip(stage: Int, remaining: Int) -> String {
        switch stage {
        case 0:
            return remaining > 1 ? "還有 \(remaining) 隻，往上拔" : "抓住葉子，往上拔"
        case 1:
            return "鬆了，再拔"
        default:
            return "快出來了"
        }
    }

    /// 名字下面那一行。
    static func note(_ harvest: GardenHarvest) -> String {
        let sprout = harvest.sprout
        if sprout.monster != nil {
            return "牠偷睡在你的土裡"
        }
        if harvest.isRecord {
            return "那天破了紀錄，長出金的"
        }
        if sprout.isGold {
            return "金的，很少見"
        }
        let grown = grownBy(sprout.group)
        return harvest.isNew ? "第一次拔到，" + grown : grown
    }

    /// 「拔到金大腿蔘，金的，很少見」；順便帶出一種土的話接在後面。
    static func harvestSpoken(_ harvest: GardenHarvest) -> String {
        let gift = harvest.giftSoil.map { "，" + giftNote($0) } ?? ""
        let age = ageNote(harvest).map { "，" + $0 } ?? ""
        return "拔到" + GardenEngine.name(of: harvest.sprout) + "，" + note(harvest) + age + gift
    }

    /// 「大腿蔘 340 年了」，剛好跨過整百年寫「大腿蔘滿 300 年了」；小怪沒有年份。
    static func ageNote(_ harvest: GardenHarvest) -> String? {
        guard let growth = harvest.growth else { return nil }
        let sprout = harvest.sprout
        let kind = GardenTables.kinds(of: sprout.group)[sprout.slot]
        if let century = growth.century {
            return kind.name + "滿 \(century) 年了"
        }
        return kind.name + " \(growth.years) 年了"
    }

    /// 「340 年」
    static func years(_ years: Int) -> String {
        "\(years) 年"
    }

    /// 「還挖到水缸土，會長出不一樣的」
    static func giftNote(_ soil: GardenSoil) -> String {
        "還挖到" + soil.name + "，會長出不一樣的"
    }

    /// 「練腿長的」
    static func grownBy(_ group: MoveGroup) -> String {
        "練" + group.rawValue + "長的"
    }

    // MARK: 圖鑑與換土

    static let dexTitle = "園子裡有誰"
    static let notFound = "還沒拔到"
    static let soilTitle = "今晚睡哪裡"

    static func kindName(_ kind: GardenKind, soil: GardenSoil) -> String {
        soil.prefix + kind.name
    }

    /// 「大腿蔘，拔過 2 隻，340 年」
    static func kindSpoken(_ row: GardenDexRow, soil: GardenSoil, years: Int) -> String {
        guard row.count >= 1 else { return notFound }
        let count = "，拔過 \(row.count) 隻，"
        return kindName(row.kind, soil: soil) + count + self.years(years)
    }

    /// 「打倒鐵鍋大王，就會拿到鐵鍋土」
    static func locked(_ soil: GardenSoil) -> String {
        guard let bossName = soil.bossName else { return "" }
        return "打倒" + bossName + "，就會拿到" + soil.name
    }

    /// 「練腿長的，拔到 1／3 種」
    static func soilNote(_ option: GardenSoilOption, group: MoveGroup) -> String {
        grownBy(group) + "，拔到 \(option.found)／\(GardenTables.kindsPerGroup) 種"
    }
}

/// 拔到誰：描邊的大字，下面兩行小字；順便挖到一種土時，第一行換成那種土。
struct GardenNameTag: View {
    let harvest: GardenHarvest

    var body: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            title
            // 挖到新土時少一行，小螢幕才不會蓋到頭頂；旁白照樣全部唸
            if harvest.giftSoil == nil {
                line(GardenText.note(harvest))
            }
            if let age = GardenText.ageNote(harvest) {
                line(age, isStrong: harvest.growth?.century != nil)
            }
            if let soil = harvest.giftSoil {
                line(GardenText.giftNote(soil))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(GardenText.harvestSpoken(harvest))
        .accessibilityIdentifier("garden-name")
    }

    /// isStrong 是滿整百年那一行，金棕底才看得出來跟平常不一樣。
    private func line(_ words: String, isStrong: Bool = false) -> some View {
        Text(words)
            .font(RencanType.callout)
            .foregroundStyle(isStrong ? Color.rencan.towerInk : Color.rencan.cardText)
            .lineLimit(1)
            .minimumScaleFactor(RencanLayout.minimumTextScale)
            .padding(.horizontal, RencanLayout.groupSpacing)
            .padding(.vertical, RencanLayout.chipVerticalPadding)
            .background(isStrong ? Color.rencan.cardTitle : Color.rencan.cardBase, in: Capsule())
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// 同一行字往一圈方向各墊一次，當作描邊（跟戰場上的數字同一種做法）。
    private var title: some View {
        word(Color.rencan.towerInk)
            .background {
                ForEach(0..<Metrics.outlineSteps, id: \.self) { index in
                    let angle = 2 * Double.pi * Double(index) / Double(Metrics.outlineSteps)
                    word(Color.rencan.towerOutline)
                        .offset(
                            x: Metrics.outlineWidth * CGFloat(cos(angle)),
                            y: Metrics.outlineWidth * CGFloat(sin(angle))
                        )
                }
            }
    }

    private func word(_ ink: Color) -> some View {
        Text(GardenEngine.name(of: harvest.sprout))
            .font(RencanType.towerGlyph(Metrics.nameSize))
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(Metrics.nameMinimumScale)
    }
}
