import RencanCore
import SwiftUI

/// 分析頁的境界段（照畫布 AnalysisRealm）：宗門卡、FFMI 走勢、突破紀錄、天梯、境界怎麼算。
/// 2026-12-13 多米說「修為」的數字看不懂：修為來源三格拿掉，突破紀錄改寫 FFMI，天梯改寫 FFMI 參考範圍。
/// 一筆紀錄都沒有時整段只有一句話。FFMI 走勢要量過體組成才有；只記修煉的人其他幾塊照樣有。
/// 數字都從 Digest 拿，這裡只排版。
struct AnalysisRealmSection: View {
    let digest: Digest

    var body: some View {
        if let realm = digest.realm {
            VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
                SectCard(sect: digest.sect)
                if !digest.ffmiHistory.isEmpty {
                    FFMIChartCard(points: digest.ffmiHistory, today: digest.today)
                }
                BreakthroughList(digest: digest)
                RealmLadder(standing: realm.standing, sex: digest.sex)
                if let sex = digest.sex {
                    RealmRulesCard(sex: sex)
                }
            }
        } else {
            emptyState
        }
    }

    /// 一張卡裡只有那句話，置中。
    private var emptyState: some View {
        Text("還沒有紀錄。回境界頁記一筆修煉或量一次體組成，這裡就會有突破紀錄和天梯。")
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .rencanCard()
    }
}
