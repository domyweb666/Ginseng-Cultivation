import RencanCore
import SwiftUI

/// 刻度尺自己的版面常數。
private enum Metrics {
    /// 文字與刻度尺之間
    static let scaleGap: CGFloat = 10
    /// 刻度尺與底下等級名之間
    static let labelGap: CGFloat = 4
}

/// 記一筆表單底下的即時預覽：這一組算出來的估計 1RM、比值、等級，下面一把等級刻度尺
/// （2026-12-20 手感層「刻度尺」；原本只有上面那兩行字，從 LiftFormView 搬出來）。
/// 數字都是 RencanCore 的 Digest.preview 算好的，這裡只排版。
struct LiftPreviewPanel: View {
    /// 遊戲層（妖怪廚房）開著時，多一行升階後攻擊加多少。
    @AppStorage(TowerCenter.enabledKey) private var isTowerOn = true
    let move: Move
    let reps: Int
    /// 這門功法現在的等級（歷來最好那一筆的）。
    let ownedLevel: Int
    /// 沒有體重可算時是 nil，改寫一句說明。
    let result: LiftPreview?

    var body: some View {
        if let result {
            VStack(alignment: .leading, spacing: Metrics.scaleGap) {
                HStack(spacing: RencanLayout.groupSpacing) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(result))
                            .font(RencanType.callout)
                        Text(nextText(result))
                            .font(RencanType.footnote)
                            .foregroundStyle(Color.rencan.textSecondary)
                        if let gain = attackGain(result) {
                            Text(TowerText.nextAttack(gain))
                                .font(RencanType.footnote)
                                .foregroundStyle(Color.rencan.strong)
                        }
                    }
                    Spacer(minLength: 0)
                    RencanChip(text: result.levelName)
                }
                LevelScale(preview: result)
            }
            .modifier(HintPanel())
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("lift-preview")
        } else {
            Text("還沒量過體重，這一筆會記下來，等級等量過體重再算。")
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
                .modifier(HintPanel())
        }
    }

    /// 居家功法沒有 1RM 可講，寫這一組做了幾下、撐了幾秒。
    private func title(_ result: LiftPreview) -> String {
        switch move.unit {
        case .reps:
            return "這一組 \(reps) 下"
        case .seconds:
            return "這一次撐 \(reps) 秒"
        case .load:
            let oneRepMax = Formulas.fmt(result.estimatedOneRepMaxKg, digits: 0)
            return "預估 1RM \(oneRepMax) 公斤・\(Formulas.fmt(result.ratio, digits: 2)) 倍體重"
        }
    }

    /// 升到下一階修為加多少，爬塔的攻擊就加多少（攻擊 = 修為）。遊戲層關著、已到化境不寫；
    /// 這一組還沒到這門功法歷來的等級也不寫：功法只算最好的那一筆，升了也不會多。
    private func attackGain(_ result: LiftPreview) -> Int? {
        guard isTowerOn, result.level >= ownedLevel, result.nextLevelName != nil else {
            return nil
        }
        return Tables.moveLevelPoints[result.level + 1] - Tables.moveLevelPoints[result.level]
    }

    private func nextText(_ result: LiftPreview) -> String {
        guard let nextLevelName = result.nextLevelName else { return "已到化境" }
        switch move.unit {
        case .reps:
            guard let count = result.countToNextLevel else { return "已到化境" }
            return "再做 \(count) 下升\(nextLevelName)"
        case .seconds:
            guard let count = result.countToNextLevel else { return "已到化境" }
            return "再撐 \(count) 秒升\(nextLevelName)"
        case .load:
            guard let kgToNext = result.kgToNextLevel else { return "已到化境" }
            return "1RM 再加 \(kgToNext) 公斤升\(nextLevelName)"
        }
    }
}

/// 等級刻度尺：入門到化境一階一格，深色那段是這一組走到哪，亮的那段是到下一階還差的。
/// 位置是 LiftPreview 算好的（scaleFraction、nextScaleFraction）。上面的字已經寫了還差多少，
/// 這把尺是給眼睛看的，VoiceOver 不念。開了減少動態效果就直接換位置。
private struct LevelScale: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let preview: LiftPreview

    var body: some View {
        VStack(spacing: Metrics.labelGap) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.rencan.soft)
                    Capsule()
                        .fill(Color.rencan.bright)
                        .frame(width: proxy.size.width * CGFloat(brightFraction))
                    Capsule()
                        .fill(Color.rencan.strong)
                        .frame(width: proxy.size.width * CGFloat(preview.scaleFraction))
                }
            }
            .frame(height: RencanLayout.barHeight)
            HStack(spacing: 0) {
                ForEach(1...LiftPreview.scaleSteps, id: \.self) { level in
                    Text(Tables.levelNames[level])
                        .font(RencanType.caption)
                        .foregroundStyle(color(of: level))
                        .lineLimit(1)
                        .minimumScaleFactor(RencanLayout.minimumTextScale)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .animation(
            reduceMotion ? nil : .easeOut(duration: RencanLayout.fadeSeconds), value: preview
        )
        .accessibilityHidden(true)
    }

    /// 亮的那段畫到下一階的刻度；已到化境就沒有亮的那段。
    private var brightFraction: Double {
        preview.nextScaleFraction ?? 0
    }

    /// 現在這一階的名字用深色字，其他用灰字。
    private func color(of level: Int) -> Color {
        level == preview.level ? Color.rencan.textPrimary : Color.rencan.textSecondary
    }
}
