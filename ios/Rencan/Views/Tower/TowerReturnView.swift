import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 最近的修煉列幾筆
    static let recentLimit = 2
    /// 標題離表單頂端多遠（上面是拖曳條）
    static let topInset: CGFloat = 32
}

/// 閉關歸來（疊在爬塔主畫面上，2026-12-20，照畫板 V2RencanReturn）：離開的這段時間人蔘精打了多少。
/// 四格數字（打倒妖怪、靈石、新的妖怪圖鑑、修為不變）、現在停在哪、最近兩筆修煉、閉關上限怎麼算，
/// 底下一顆「收下」。只在使用者自己點開爬塔時才出現；成果是 TowerEngine.settle 算好累積下來的，
/// 這裡只排版。修為那一格永遠寫「不變」：閉關只拿得到靈石與圖鑑。
struct TowerReturnView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TowerCenter.self) private var towers
    let digest: Digest
    /// 打開那一刻的成果。用值傳進來：按了收下、表單還在往下收的時候，數字不會先變成零。
    let run: TowerRun

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                    heading
                    numbers
                    stopCard
                    recentCard
                    Text(TowerText.footnote)
                        .font(RencanType.footnote)
                        .foregroundStyle(Color.rencan.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.top, Metrics.topInset)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
            Button(TowerText.collect) {
                towers.collectReturn()
                dismiss()
            }
            .buttonStyle(RencanPrimaryButtonStyle())
            .padding(.horizontal, RencanLayout.screenMargin)
            .padding(.vertical, RencanLayout.groupSpacing)
            .accessibilityIdentifier("tower-return-collect")
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.large])
    }

    /// 「人蔘精閉關了 8 小時」與大標題；離開得比上限久就多一句。
    private var heading: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            Text(TowerText.returnLead(run))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
            Text(TowerText.returnTitle)
                .font(RencanType.pageTitle)
                .foregroundStyle(Color.rencan.strong)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("tower-return-title")
            if TowerText.isOverCap(run) {
                Text(TowerText.overCap)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    /// 四格數字，兩格一排。
    private var numbers: some View {
        VStack(spacing: RencanLayout.itemSpacing) {
            StatPanel {
                StatCell(
                    value: TowerText.number(run.kills), unit: TowerText.killsUnit,
                    caption: TowerText.killsCaption
                )
                StatCell(
                    value: TowerText.gained(run.stones), unit: "", caption: TowerText.stonesCaption
                )
            }
            StatPanel {
                StatCell(
                    value: TowerText.number(run.newCodes.count), unit: TowerText.newCodesUnit,
                    caption: TowerText.newCodesCaption
                )
                StatCell(
                    value: TowerText.pointsUnchanged, unit: "", caption: TowerText.pointsCaption
                )
            }
        }
    }

    /// 現在停在哪。
    private var stopCard: some View {
        let power = TowerPower(digest: digest, loadout: towers.loadout)
        let scene = TowerReporter.scene(towers.progress, power: power)
        let hint = TowerReporter.gateHint(towers.progress, digest: digest)
        return VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(TowerText.stopTitle(scene))
                .font(RencanType.headline)
            Text(TowerText.stopBody(scene, hint: hint))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .rencanCard()
        .accessibilityElement(children: .combine)
    }

    /// 日期最新的兩筆修煉（同一天看記的先後），新的在上。
    private var recentLifts: [LiftEntry] {
        let newestFirst = digest.lifts.sorted { left, right in
            (left.date, left.createdAtMs) > (right.date, right.createdAtMs)
        }
        return Array(newestFirst.prefix(Metrics.recentLimit))
    }

    /// 最近的修煉，下面一行寫閉關上限怎麼來的：練得越久，能閉關越久。
    private var recentCard: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(TowerText.recentTitle)
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(recentLifts, id: \.id) { lift in
                Text(TowerText.liftLine(lift, today: digest.today))
                    .font(RencanType.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(TowerText.capLine(trainDays: digest.trainDays))
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("tower-return-cap")
        }
        .modifier(HintPanel())
    }
}
