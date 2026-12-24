import RencanCore
import SwiftUI

private enum Metrics {
    /// 沒有陰影的白卡左右內距（畫布 16）
    static let cardPadding: CGFloat = 16
    /// 展開時箭頭轉向下
    static let expandedChevronDegrees: Double = 90
}

/// 「境界怎麼算」：一列可以點開的說明，底下一句摘要（畫布 AnalysisRealm）。
/// 2026-12-09 境界改看修為（.vibe/修為制規則.md），點開後的段落跟著重寫：只講修為由哪三樣組成，
/// 一分換多少這類數字不寫（多米要規則藏起來）；體脂門檻從 Sex 拿，男女寫法不同。
struct RealmRulesCard: View {
    let sex: Sex
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            VStack(alignment: .leading, spacing: 0) {
                toggleRow
                if isExpanded {
                    details
                }
                RowDivider()
                HealthSourcesRow()
            }
            .padding(.horizontal, Metrics.cardPadding)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
            Text(summary)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .padding(.horizontal, Metrics.cardPadding)
        }
    }

    private var toggleRow: some View {
        Button {
            withAnimation { isExpanded.toggle() }
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                Text("境界怎麼算")
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.textPrimary)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textTertiary)
                    .rotationEffect(.degrees(isExpanded ? Metrics.expandedChevronDegrees : 0))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: RencanLayout.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isExpanded ? "已展開" : "已收起")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(formulaNote)
            Text(physiqueNote)
            Text(scaleNote)
            Text(sectNote)
            Text(guestNote)
        }
        .font(RencanType.subheadline)
        .foregroundStyle(Color.rencan.textSecondary)
        .padding(.bottom, Metrics.cardPadding)
    }

    private var bodyFatLimit: String {
        Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
    }

    /// 卡片底下那一句。
    private var summary: String {
        "境界看修為：修煉天數、功法等級、體魄三樣加起來。"
            + "體脂超過 \(bodyFatLimit)% 算根基不穩，那一次不算進體魄。"
    }

    private var formulaNote: String {
        "境界看修為，修為是三樣加起來：道行（有記修煉的日子，一天算一次）、"
            + "功法（每門功法練到過的最高等級）、體魄（量過的 FFMI）。"
            + "每個大境界分初、中、後期，修為到了就突破。"
    }

    private var physiqueNote: String {
        let base =
            "體魄看 FFMI（去脂體重 ÷ 身高²，再照身高調整）。"
            + "去脂體重是體重扣掉脂肪，包含肌肉、骨頭和水分。"
            + "FFMI 越高體魄越多，而且越往上，多 0.1 給的越多。"
            + "體脂超過 \(bodyFatLimit)% 的那一次不算進體魄，道行和功法照算。"
        switch sex {
        case .male:
            return base
        case .female:
            return base + "女生用女生自己的標準算，不用算成男生。"
        }
    }

    private var scaleNote: String {
        "體脂計不太準，所以體魄看 \(Tables.realmAverageWindowDays) 天內"
            + "最近 \(Tables.realmAverageCount) 次的平均。修為只算最高的那一次，升上去就不會掉。"
            + "建議每月固定一天，早上起床上完廁所、還沒吃東西時量。"
    }

    private var sectNote: String {
        "宗門身分同時看修煉天數（有記錄訓練的日子）和到過的最高境界："
            + "外門、內門只看天數，真傳要金丹、長老要元嬰、太上長老要化神。"
    }

    private var guestNote: String {
        "到了元嬰但天數不夠，先當客卿；天數超過 100 天但還沒到金丹，會成為執事。"
            + "身分跟境界一樣，升上去就不會掉。"
    }
}
