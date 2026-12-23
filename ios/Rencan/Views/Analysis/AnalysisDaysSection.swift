import RencanCore
import SwiftUI

/// 分析頁第二層的「修煉天數」（2026-12-23 介面重排）：上面兩格數字（本週、累計修煉），
/// 下面是原本功法段的「最近修煉」清單（RecentLiftsList，點一列進編輯）。
/// 兩格數字原本在境界頁，這次搬來；這一週還沒練、以前練過時不放「本週 0 天」，只放累計
/// （2026-11-25 多米定，跟境界頁原本的寫法一樣）。一天都沒練過時兩格都不放（不擺兩個 0），
/// 只剩清單自己的那句「還沒有修煉紀錄」。
/// 數字都從 Digest 拿，這裡只排版。
struct AnalysisDaysSection: View {
    let digest: Digest

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
            if digest.trainDays >= 1 {
                stats
            }
            RecentLiftsList(today: digest.today, totalCount: digest.lifts.count)
        }
    }

    private var stats: some View {
        StatPanel {
            if digest.weekCount >= 1 {
                StatCell(value: String(digest.weekCount), unit: "天", caption: "本週")
            }
            StatCell(value: String(digest.trainDays), unit: "天", caption: "累計修煉")
        }
    }
}
