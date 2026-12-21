import RencanCore
import SwiftUI

/// 三張卡的版面常數。
private enum Metrics {
    static let maximumWidth: CGFloat = 340
    static let artHeight: CGFloat = 132
    static let dimOpacity: Double = 0.55
    static let fullPercent: Double = 100
}

/// 疊在戰場上的卡：打贏關主、關主跑掉、你回來了。後面照樣在打，不看這張卡也不會耽誤。
struct TowerCardOverlay: View {
    let card: TowerCard
    /// 現在打到哪（打贏之後就是下一層）
    let progress: TowerProgress
    let trainDays: Int
    let onClose: () -> Void
    let onLog: () -> Void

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
            case .lost(let target, let healthLeft, let hint):
                lost(target, healthLeft: healthLeft, hint: hint)
            case .returned(let run):
                returned(run)
            }
        }
        .multilineTextAlignment(.center)
        .padding(RencanLayout.cardPadding)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func won(_ cleared: TowerProgress, stones: Int) -> some View {
        art("tower-lift")
        heading(TowerText.wonTitle(cleared))
        note(TowerText.wonBody(stones, next: progress))
        Button(TowerText.keepGoing, action: onClose)
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("tower-card-close")
    }

    @ViewBuilder
    private func lost(
        _ target: TowerTarget, healthLeft: Double, hint: TowerBossHint
    ) -> some View {
        TowerArt(code: target.code, name: target.name, size: Metrics.artHeight)
        heading(TowerText.lostTitle(target))
        note(TowerText.lostBody(healthLeft: healthLeft, hint: hint))
        if let step = hint.moveStep {
            Text(TowerText.stepLine(step))
                .font(RencanType.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .modifier(HintPanel())
        }
        if hint.canUpgrade {
            note(TowerText.upgradeToo)
        }
        VStack(spacing: RencanLayout.itemSpacing) {
            Button(TowerText.logButton, action: onLog)
                .buttonStyle(RencanPrimaryButtonStyle())
                .accessibilityIdentifier("tower-card-log")
            Button(TowerText.backToMonsters, action: onClose)
                .buttonStyle(RencanSecondaryButtonStyle())
                .accessibilityIdentifier("tower-card-close")
        }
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
            if run.floorsCleared > 0 {
                StatCell(
                    value: TowerText.number(run.floorsCleared), unit: TowerText.floorsUnit,
                    caption: TowerText.floorsCaption
                )
            }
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
