import RencanCore
import SwiftUI

/// 這幾張卡自己的版面常數（數值照畫布「介面重排 2026-12-23」第三張）。
private enum Metrics {
    /// 卡的內距（跟境界碑下面的白卡一樣 16）
    static let cardInset: CGFloat = 16
    /// 卡名、結論、小字三行之間：同一塊字，貼近一點
    static let lineSpacing: CGFloat = 4
    /// 右邊縮圖那一格的寬與高
    static let thumbnailWidth: CGFloat = 64
    static let thumbnailHeight: CGFloat = 44
    /// 卡名旁邊的小紅點（跟分頁列上的一樣大），與它離卡名多遠
    static let badgeSize: CGFloat = 8
    static let badgeGap: CGFloat = 6
    /// 修煉天數卡的七個點：直徑、點與點之間、沒練那天的框線
    static let dotSize: CGFloat = 6
    static let dotGap: CGFloat = 3
    static let dotStroke: CGFloat = 1
}

/// 分析頁第一層的結論卡（2026-12-23 介面重排，多米定案）：功法、境界、修煉天數、成就四張，等重、
/// 沒有說明文字，一張一句結論，點了才往下一層（準則 3-48：第一屏先講答案，圖表與規則收到第二層）。
/// 句子怎麼寫在 RencanCore 的 AnalysisHeadline，這裡只排版與畫縮圖。
/// 成就那張要看「點開看過了沒」，在 AchievementsEntryCard。
struct AnalysisCards: View {
    @Environment(AppFlow.self) private var flow
    let digest: Digest

    var body: some View {
        switch headlineResult {
        case .success(let headline):
            cards(headline)
        case .failure(let error):
            // 算不出來時照實說，不放四張空卡。Digest 建得出來日期就是好的，正常到不了這裡。
            Text(RencanError.message(for: error))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .rencanCard()
        }
    }

    private var headlineResult: Result<AnalysisHeadline, Error> {
        Result { try AnalysisHeadline(digest: digest) }
    }

    private func cards(_ headline: AnalysisHeadline) -> some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            AnalysisCard(
                title: "功法", headline: headline.gong, identifier: "analysis-card-gong",
                action: { flow.analysisDetail = .gong },
                thumbnail: { MoveRadarThumbnail(cards: digest.moveCards) }
            )
            // 走勢畫的是第二層那張 FFMI 走勢圖的同一串數字；還沒量過體組成就空著。
            AnalysisCard(
                title: "境界", headline: headline.realm, identifier: "analysis-card-realm",
                action: { flow.analysisDetail = .realm },
                thumbnail: { Sparkline(values: digest.ffmiHistory.map(\.ffmi), label: "") }
            )
            AnalysisCard(
                title: "修煉天數", headline: headline.days, identifier: "analysis-card-days",
                action: { flow.analysisDetail = .days },
                thumbnail: { WeekDots(marks: headline.weekMarks) }
            )
            AchievementsEntryCard(digest: digest)
        }
    }
}

/// 一張結論卡：左上卡名、一句粗體結論、一行灰色小字，右邊一個小縮圖，最右箭頭。
/// 整張是一顆按鈕（點了往下一層一律右側箭頭，準則 3-28）。
/// 結論放不下就換行；字級調到輔助使用的大小時縮圖收起來，寬度讓給字，不切字。
/// 縮圖純裝飾，旁白只唸卡名與兩行字。
struct AnalysisCard<Thumbnail: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let title: String
    private let headline: CardHeadline
    private let hasBadge: Bool
    private let identifier: String
    private let action: () -> Void
    private let thumbnail: Thumbnail

    /// hasBadge 是卡名旁邊掛不掛小紅點（成就卡有新成就時）。
    init(
        title: String, headline: CardHeadline, hasBadge: Bool = false, identifier: String,
        action: @escaping () -> Void, @ViewBuilder thumbnail: () -> Thumbnail
    ) {
        self.title = title
        self.headline = headline
        self.hasBadge = hasBadge
        self.identifier = identifier
        self.action = action
        self.thumbnail = thumbnail()
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RencanLayout.groupSpacing) {
                texts
                if !dynamicTypeSize.isAccessibilitySize {
                    thumbnail
                        .frame(width: Metrics.thumbnailWidth, height: Metrics.thumbnailHeight)
                        .accessibilityHidden(true)
                }
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: RencanLayout.tapTarget)
            .rencanCard(verticalPadding: Metrics.cardInset, horizontalPadding: Metrics.cardInset)
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel([title, headline.conclusion, headline.detail].joined(separator: "，"))
        .accessibilityIdentifier(identifier)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            HStack(spacing: Metrics.badgeGap) {
                Text(title)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textPrimary)
                if hasBadge {
                    Circle()
                        .fill(Color.rencan.destructive)
                        .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                }
            }
            Text(headline.conclusion)
                .font(RencanType.headline)
                .foregroundStyle(Color.rencan.textPrimary)
            Text(headline.detail)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 修煉天數卡右邊的七個點：這一週週一到週日，練過的那幾天實心，沒練的空心。
private struct WeekDots: View {
    let marks: [Bool]

    var body: some View {
        HStack(spacing: Metrics.dotGap) {
            ForEach(marks.indices, id: \.self) { index in
                dot(isFilled: marks[index])
                    .frame(width: Metrics.dotSize, height: Metrics.dotSize)
            }
        }
    }

    @ViewBuilder
    private func dot(isFilled: Bool) -> some View {
        if isFilled {
            Circle()
                .fill(Color.rencan.strong)
        } else {
            Circle()
                .strokeBorder(Color.rencan.textSecondary, lineWidth: Metrics.dotStroke)
        }
    }
}
