import RencanCore
import SwiftUI

private enum Metrics {
    /// 區塊標題比卡片往內縮一點（畫布 margin 0 4）
    static let titleInset: CGFloat = 4
    /// 卡片上下內距（畫布 6）
    static let cardVerticalPadding: CGFloat = 6
    /// 境界名那一欄的寬度（畫布 44）
    static let nameWidth: CGFloat = 44
}

/// 天梯：大境界由高到低排，每列寫境界名和一句白話描述（realm.plainNote，例如「還是小菜雞」），
/// 現在那一列鋪底色，描述底下多一行「你在這裡・後期」。
/// 2026-12-13 多米說右邊的「修為 800」看不懂，不寫數字，改寫描述。
struct RealmLadder: View {
    let standing: RealmStanding

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            SectionTitle(text: "天梯")
                .padding(.horizontal, Metrics.titleInset)
            VStack(spacing: 0) {
                ForEach(Array(Tables.realms.indices.reversed()), id: \.self) { index in
                    row(index)
                }
            }
            .padding(.horizontal, RencanLayout.itemSpacing)
            .padding(.vertical, Metrics.cardVerticalPadding)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
        }
    }

    private func row(_ index: Int) -> some View {
        let isCurrent = index == standing.realmIndex
        let realm = Tables.realms[index]
        let here = "你在這裡・" + Tables.stages[standing.stageIndex]
        let tone = isCurrent ? Color.rencan.strong : Color.rencan.textSecondary
        return HStack(spacing: RencanLayout.groupSpacing) {
            Text(realm.name)
                .font(RencanType.termBody)
                .foregroundStyle(isCurrent ? Color.rencan.strong : Color.rencan.textPrimary)
                .frame(minWidth: Metrics.nameWidth, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                Text(realm.plainNote)
                    .font(isCurrent ? RencanType.footnote.weight(.semibold) : RencanType.footnote)
                if isCurrent {
                    Text(here)
                        .font(RencanType.caption)
                }
            }
            .foregroundStyle(tone)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, RencanLayout.itemSpacing)
        .frame(minHeight: RencanLayout.tapTarget)
        .background {
            if isCurrent {
                RoundedRectangle(cornerRadius: RencanLayout.fieldCornerRadius)
                    .fill(Color.rencan.soft)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(realm.name)，\(realm.plainNote)" + (isCurrent ? "，" + here : "")
        )
    }
}
