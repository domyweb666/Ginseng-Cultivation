import RencanCore
import SwiftUI

/// 兩張卡的版面常數。
private enum Metrics {
    static let maximumWidth: CGFloat = 340
    static let artHeight: CGFloat = 132
    static let nextBossSize: CGFloat = 56
    static let lineGap: CGFloat = 2
    static let dimOpacity: Double = 0.55
    static let fullPercent: Double = 100
}

/// 疊在戰場上的卡：打贏關主、你回來了。後面照樣在打，不看這張卡也不會耽誤。
struct TowerCardOverlay: View {
    let card: TowerCard
    /// 現在打到哪（打贏之後就是下一層）
    let progress: TowerProgress
    let trainDays: Int
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.rencan.towerPlate.opacity(Metrics.dimOpacity)
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                content
                ScrollView { content }
            }
            .background(
                Color.rencan.canvas,
                in: RoundedRectangle(cornerRadius: RencanLayout.heroCornerRadius)
            )
            .frame(maxWidth: Metrics.maximumWidth)
            .padding(RencanLayout.screenMargin)
        }
        .foregroundStyle(Color.rencan.textPrimary)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("tower-card")
    }

    private var content: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            switch card {
            case .won(let cleared, let stones):
                won(cleared, stones: stones)
            case .returned(let run):
                returned(run)
            }
        }
        .multilineTextAlignment(.center)
        .padding(RencanLayout.cardPadding)
        .frame(maxWidth: .infinity)
    }

    /// 列出是哪幾門、各幾組打倒牠的，下一隻是誰、怕什麼。
    @ViewBuilder
    private func won(_ cleared: TowerProgress, stones: Int) -> some View {
        art("tower-lift")
        heading(TowerText.wonTitle(cleared))
        note(TowerText.wonNote)
        VStack(spacing: RencanLayout.itemSpacing) {
            ForEach(TowerReporter.hits(cleared), id: \.move.key) { hit in
                HStack {
                    Text(hit.move.name)
                    Spacer(minLength: RencanLayout.itemSpacing)
                    Text(TowerText.setCount(hit.count))
                        .font(RencanType.callout.monospacedDigit())
                }
                .font(RencanType.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
        .modifier(HintPanel())
        nextBoss
        Button(TowerText.collectStones(stones), action: onClose)
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("tower-card-close")
    }

    private var nextBoss: some View {
        let zone = TowerText.zone(of: progress)
        return HStack(spacing: RencanLayout.groupSpacing) {
            TowerArt(code: zone.bossCode, name: zone.bossName, size: Metrics.nextBossSize)
            VStack(alignment: .leading, spacing: Metrics.lineGap) {
                Text(TowerText.nextBoss(progress))
                    .font(RencanType.callout)
                note(TowerText.leftForNext(progress.chargeTotal))
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func returned(_ run: TowerRun) -> some View {
        let cap = Double(TowerTables.seclusionHours(trainDays: trainDays))
        let share = run.foughtSeconds / (cap * TowerTables.secondsPerHour)
        art("tower-sit")
        heading(TowerText.returnTitle)
        VStack(spacing: RencanLayout.itemSpacing) {
            Text(TowerText.awayLine(run))
                .font(RencanType.callout)
            ProgressBar(percent: share * Metrics.fullPercent, fillColor: Color.rencan.strong)
                .accessibilityHidden(true)
            note(TowerText.capLine(trainDays: trainDays))
        }
        StatPanel {
            StatCell(
                value: TowerText.number(run.kills), unit: TowerText.killsUnit,
                caption: TowerText.killsCaption
            )
            StatCell(
                value: TowerText.gained(run.stones), unit: "", caption: TowerText.stonesCaption
            )
        }
        .lineLimit(1)
        .minimumScaleFactor(RencanLayout.minimumTextScale)
        .multilineTextAlignment(.leading)
        Button(TowerText.collect, action: onClose)
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("tower-card-close")
    }

    private func art(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(height: Metrics.artHeight)
            .accessibilityHidden(true)
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(RencanType.realmHeader)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("tower-card-title")
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
