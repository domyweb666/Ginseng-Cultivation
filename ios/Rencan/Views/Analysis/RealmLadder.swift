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

/// 天梯：大境界由高到低排，每列寫境界名、一句說明、右邊 FFMI 參考範圍，現在那一列鋪底色並寫「你在這裡・後期」。
/// 2026-12-13 多米說右邊的「修為 800」看不懂，改寫 FFMI 範圍（像以前七境那樣）。範圍只是參考：
/// 境界照修為算，練得勤、功法高的人會比 FFMI 先升上去，所以卡片底下寫一句說明。
/// 沒選性別時不知道用哪一組數字，右邊不寫。
struct RealmLadder: View {
    let standing: RealmStanding
    let sex: Sex?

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
            if sex != nil {
                Text("右邊是 FFMI 參考範圍。境界看修為，練得勤、功法練得高，會比 FFMI 先升上去。")
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                    .padding(.horizontal, Metrics.titleInset)
            }
        }
    }

    private func row(_ index: Int) -> some View {
        let isCurrent = index == standing.realmIndex
        let realm = Tables.realms[index]
        let note = isCurrent ? "你在這裡・" + Tables.stages[standing.stageIndex] : realm.summary
        let tone = isCurrent ? Color.rencan.strong : Color.rencan.textSecondary
        let range = rangeText(index)
        return HStack(spacing: RencanLayout.groupSpacing) {
            Text(realm.name)
                .font(RencanType.termBody)
                .foregroundStyle(isCurrent ? Color.rencan.strong : Color.rencan.textPrimary)
                .frame(minWidth: Metrics.nameWidth, alignment: .leading)
            Text(note)
                .font(isCurrent ? RencanType.footnote.weight(.semibold) : RencanType.footnote)
                .foregroundStyle(tone)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(range)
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
        .accessibilityLabel("\(realm.name)，\(note)" + (range.isEmpty ? "" : "，FFMI \(range)"))
    }

    /// 第幾境的 FFMI 參考範圍：最低一境「19.5 以下」、中間「19.5–21」、最高一境「25.5 以上」。
    /// 切點從 RencanCore 拿（sex.realmReferenceFFMI），這裡只決定怎麼寫；整數不帶小數。
    private func rangeText(_ index: Int) -> String {
        guard let bounds = sex?.realmReferenceFFMI else { return "" }
        let upper = bounds.indices.contains(index) ? bounds[index] : nil
        let lower = bounds.indices.contains(index - 1) ? bounds[index - 1] : nil
        switch (lower, upper) {
        case (nil, let upper?):
            return Self.text(upper) + " 以下"
        case (let lower?, nil):
            return Self.text(lower) + " 以上"
        case (let lower?, let upper?):
            return Self.text(lower) + "–" + Self.text(upper)
        case (nil, nil):
            return ""
        }
    }

    private static func text(_ bound: Double) -> String {
        Formulas.fmt(bound, digits: bound == bound.rounded() ? 0 : 1)
    }
}
