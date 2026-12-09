import RencanCore
import SwiftUI

private enum Metrics {
    /// 區塊標題比卡片往內縮一點，跟突破紀錄、天梯一樣
    static let titleInset: CGFloat = 4
}

/// 分析頁的境界段（照畫布 AnalysisRealm）：宗門卡、修為來源、FFMI 走勢、突破紀錄、天梯、境界怎麼算。
/// 一筆紀錄都沒有時整段只有一句話。FFMI 走勢要量過體組成才有；只記修煉的人其他幾塊照樣有。
/// 數字都從 Digest 拿，這裡只排版。
struct AnalysisRealmSection: View {
    let digest: Digest

    var body: some View {
        if let realm = digest.realm {
            VStack(alignment: .leading, spacing: RencanLayout.sectionSpacing) {
                SectCard(sect: digest.sect)
                cultivationPanel(realm.cultivation)
                if !digest.ffmiHistory.isEmpty {
                    FFMIChartCard(points: digest.ffmiHistory, today: digest.today)
                }
                BreakthroughList(breakthroughs: digest.breakthroughs, today: digest.today)
                RealmLadder(standing: realm.standing)
                if let sex = digest.sex {
                    RealmRulesCard(sex: sex)
                }
            }
        } else {
            emptyState
        }
    }

    /// 修為來源：道行、功法、體魄三個數字，加起來就是境界碑上的修為。還沒量過體組成的人體魄是 0。
    private func cultivationPanel(_ cultivation: Cultivation) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: "修為來源")
                .padding(.horizontal, Metrics.titleInset)
            StatPanel {
                StatCell(value: String(cultivation.dayPoints), unit: "", caption: "道行")
                StatCell(value: String(cultivation.movePoints), unit: "", caption: "功法")
                StatCell(value: String(cultivation.physiquePoints), unit: "", caption: "體魄")
            }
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
