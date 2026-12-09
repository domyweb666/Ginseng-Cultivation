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

/// 天梯：大境界由高到低排，每列右邊寫到那一境要多少修為，現在那一列鋪底色並寫「你在這裡・後期」。
/// 修為門檻男女同一張表（Tables.stageThresholds），所以不用看性別。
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
        let note = isCurrent ? "你在這裡・" + Tables.stages[standing.stageIndex] : realm.summary
        let tone = isCurrent ? Color.rencan.strong : Color.rencan.textSecondary
        let required = requiredText(index)
        return HStack(spacing: RencanLayout.groupSpacing) {
            Text(realm.name)
                .font(RencanType.termBody)
                .foregroundStyle(isCurrent ? Color.rencan.strong : Color.rencan.textPrimary)
                .frame(minWidth: Metrics.nameWidth, alignment: .leading)
            Text(note)
                .font(isCurrent ? RencanType.footnote.weight(.semibold) : RencanType.footnote)
                .foregroundStyle(tone)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(required)
                .font(RencanType.footnote)
                .foregroundStyle(tone)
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
        .accessibilityLabel("\(realm.name)，\(note)，\(required)")
    }

    /// 到這一境要多少修為：那一境初期的門檻，例如「修為 700」。表對不上時留白，不亂寫數字。
    private func requiredText(_ index: Int) -> String {
        let position = index * Tables.stages.count
        guard Tables.stageThresholds.indices.contains(position) else { return "" }
        return "修為 " + String(Tables.stageThresholds[position])
    }
}
