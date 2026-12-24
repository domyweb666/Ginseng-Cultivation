import Foundation

// 成就目錄：30 張，五類（修煉 8、功法 6、體魄 6、境界與宗門 7、秘密 3）。
// 門檻全部暫定（設計文件第 2 節），改只改這裡；拿到那天是從紀錄重算的，門檻改了也跟著重算。
// 每張寫成一個常數再排成一行陣列：多行陣列 swift-format 要尾逗號、SwiftLint 不准（同 Tables.swift）。
// 境界那幾張的門檻是期別序號，宗門那幾張是 Tables.ranks 的位置，都從表算，不另寫數字。

public enum AchievementCatalog {
    /// 全部成就，照成就頁由上到下的順序。
    public static let all = training + gong + physique + realm + secret

    /// 除夕（農曆年的最後一天），2020 到 2035 年。農曆要查表才知道：Foundation 的農曆
    /// 在 Linux 與 iOS 算出來不保證一樣，所以寫死。2036 年以後要補。
    static let newYearsEves = Set(eves2020s + eves2024s + eves2028s + eves2032s)

    private static let training = [x01, x02, x03, x04, x05, x06, x07, x08]
    private static let gong = [g01, g02, g03, g04, g05, g06]
    private static let physique = [t01, t02, t03, t04, t05, t06]
    private static let realm = [j01, j02, j03, j04, j05, j06, j07]
    private static let secret = [m01, m02, m03]

    private static let eves2020s = ["2020-01-24", "2021-02-11", "2022-01-31", "2023-01-21"]
    private static let eves2024s = ["2024-02-09", "2025-01-28", "2026-02-16", "2027-02-05"]
    private static let eves2028s = ["2028-01-25", "2029-02-12", "2030-02-02", "2031-01-22"]
    private static let eves2032s = ["2032-02-10", "2033-01-30", "2034-02-18", "2035-02-07"]

    /// 某個大境界的初期是第幾個期別序號（境界那幾張的門檻）。
    private static func realmStart(_ realmIndex: Int) -> Double {
        Double(realmIndex * Tables.stages.count)
    }

    /// 宗門身分在 Tables.ranks 的位置：內門弟子、真傳弟子、長老。
    private static let innerDiscipleRank: Double = 2
    private static let trueDiscipleRank: Double = 3
    private static let elderRank: Double = 4
    /// 築基中期：入道之後第一次往上走一期。
    private static let firstStepStageRank: Double = 1
    /// 金丹、元嬰、飛升在 Tables.realms 的位置。
    private static let coreRealmIndex = 1
    private static let nascentRealmIndex = 2
    private static let ascensionRealmIndex = 5
    /// 功法等級在 Tables.levelNames 的位置：入門、大成、化境。
    private static let enteredLevel: Double = 1
    private static let accomplishedLevel: Double = 3
    private static let transcendentLevel: Double = 5

    // MARK: 修煉

    private static let x01 = Achievement(
        code: "X01", category: .training, name: "初入山門", condition: "記下第一筆修煉。",
        glyph: "始", metric: .trainDays, goal: 1
    )
    private static let x02 = Achievement(
        code: "X02", category: .training, name: "七日之功", condition: "有修煉的日子，加起來 7 天。",
        glyph: "七", metric: .trainDays, goal: 7
    )
    private static let x03 = Achievement(
        code: "X03", category: .training, name: "一月之功",
        condition: "有修煉的日子，加起來 30 天。中間隔幾天都算。", glyph: "卅", metric: .trainDays,
        goal: 30
    )
    private static let x04 = Achievement(
        code: "X04", category: .training, name: "百日之功",
        condition: "有修煉的日子，加起來 100 天。中間隔幾天都算。", glyph: "百", metric: .trainDays,
        goal: 100
    )
    private static let x05 = Achievement(
        code: "X05", category: .training, name: "寒來暑往",
        condition: "有修煉的日子，加起來 365 天。中間隔幾天都算。", glyph: "年", metric: .trainDays,
        goal: 365
    )
    private static let x06 = Achievement(
        code: "X06", category: .training, name: "千鈞",
        condition: "槓上的重量乘次數、組數，加起來 1 萬公斤。", glyph: "鈞", metric: .liftedKg,
        goal: 10_000
    )
    private static let x07 = Achievement(
        code: "X07", category: .training, name: "移山",
        condition: "槓上的重量乘次數、組數，加起來 10 萬公斤。", glyph: "山", metric: .liftedKg,
        goal: 100_000
    )
    private static let x08 = Achievement(
        code: "X08", category: .training, name: "出關",
        condition: "停了 \(Tables.returnGapDays) 天以上，又回來記一筆修煉。", glyph: "關",
        metric: .returned, goal: 1
    )

    // MARK: 功法

    private static let g01 = Achievement(
        code: "G01", category: .gong, name: "初窺門徑", condition: "一門功法練到入門。", glyph: "入",
        metric: .bestMoveLevel, goal: enteredLevel
    )
    private static let g02 = Achievement(
        code: "G02", category: .gong, name: "一門大成", condition: "一門功法練到大成。", glyph: "成",
        metric: .bestMoveLevel, goal: accomplishedLevel
    )
    private static let g03 = Achievement(
        code: "G03", category: .gong, name: "出神入化", condition: "一門功法練到化境。", glyph: "化",
        metric: .bestMoveLevel, goal: transcendentLevel
    )
    private static let g04 = Achievement(
        code: "G04", category: .gong, name: "三才", condition: "腿、推、拉三排，各有一門練到入門。",
        glyph: "才", metric: .coveredGroups, goal: Double(MoveGroup.gymRows.count)
    )
    private static let g05 = Achievement(
        code: "G05", category: .gong, name: "涉獵六門", condition: "練過 6 門不同的功法。", glyph: "六",
        metric: .distinctMoves, goal: 6
    )
    private static let g06 = Achievement(
        code: "G06", category: .gong, name: "博採眾長", condition: "腿推拉十二門功法都練過。", glyph: "博",
        metric: .distinctMoves, goal: Double(Tables.gymMoves.count)
    )

    // MARK: 體魄

    private static let t01 = Achievement(
        code: "T01", category: .physique, name: "初次內視", condition: "記下第一筆體組成。", glyph: "視",
        metric: .measurementCount, goal: 1
    )
    private static let t02 = Achievement(
        code: "T02", category: .physique, name: "十度內觀", condition: "記了 10 次體組成。", glyph: "觀",
        metric: .measurementCount, goal: 10
    )
    private static let t03 = Achievement(
        code: "T03", category: .physique, name: "根基穩固", condition: "第一次量到體脂在門檻以內。",
        glyph: "穩", metric: .stableBodyFat, goal: 1
    )
    private static let t04 = Achievement(
        code: "T04", category: .physique, name: "更上一層",
        condition: "FFMI（近三次平均）比以前都高，累計 3 次。", glyph: "層", metric: .physiqueHighs,
        goal: 3
    )
    private static let t05 = Achievement(
        code: "T05", category: .physique, name: "日進不已",
        condition: "FFMI（近三次平均）比以前都高，累計 10 次。", glyph: "進", metric: .physiqueHighs,
        goal: 10
    )
    private static let t06 = Achievement(
        code: "T06", category: .physique, name: "半載內觀",
        condition: "第一次量體組成之後滿 180 天，又量了一次。", glyph: "載",
        metric: .measuringSpanDays, goal: 180
    )

    // MARK: 境界與宗門

    private static let j01 = Achievement(
        code: "J01", category: .realm, name: "初次突破", condition: "境界第一次往上走，到築基中期。",
        glyph: "破", metric: .stageRank, goal: firstStepStageRank
    )
    private static let j02 = Achievement(
        code: "J02", category: .realm, name: "結丹", condition: "突破到金丹。", glyph: "丹",
        metric: .stageRank, goal: realmStart(coreRealmIndex)
    )
    private static let j03 = Achievement(
        code: "J03", category: .realm, name: "元嬰出竅", condition: "突破到元嬰。", glyph: "嬰",
        metric: .stageRank, goal: realmStart(nascentRealmIndex)
    )
    private static let j04 = Achievement(
        code: "J04", category: .realm, name: "飛升", condition: "突破到飛升。", glyph: "升",
        metric: .stageRank, goal: realmStart(ascensionRealmIndex)
    )
    private static let j05 = Achievement(
        code: "J05", category: .realm, name: "名入內門", condition: "宗門身分升到內門弟子。", glyph: "門",
        metric: .sectRank, goal: innerDiscipleRank
    )
    private static let j06 = Achievement(
        code: "J06", category: .realm, name: "真傳", condition: "宗門身分升到真傳弟子。", glyph: "傳",
        metric: .sectRank, goal: trueDiscipleRank
    )
    private static let j07 = Achievement(
        code: "J07", category: .realm, name: "坐鎮一方", condition: "宗門身分升到長老。", glyph: "鎮",
        metric: .sectRank, goal: elderRank
    )

    // MARK: 秘密

    private static let m01 = Achievement(
        code: "M01", category: .secret, name: "夜半練功", condition: "半夜 12 點到 4 點之間記下一筆修煉。",
        glyph: "夜", metric: .midnightLift, goal: 1
    )
    private static let m02 = Achievement(
        code: "M02", category: .secret, name: "守歲", condition: "除夕那天記下一筆修煉。", glyph: "歲",
        metric: .newYearsEveLift, goal: 1
    )
    private static let m03 = Achievement(
        code: "M03", category: .secret, name: "四年一遇", condition: "2 月 29 日那天記下一筆修煉。",
        glyph: "閏", metric: .leapDayLift, goal: 1
    )
}
