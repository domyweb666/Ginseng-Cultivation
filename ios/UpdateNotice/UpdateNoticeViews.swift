import SwiftUI

/// 掛在 app 最外層的那一層：有「新功能」就顯示新功能卡，否則有「有新版本」就顯示提示卡。
/// 兩張都是蓋在畫面上的卡片（不是系統的 Alert，也不是表單），不會跟 app 自己彈的表單搶。
/// 一次只顯示一張；兩張都有時先看新功能，關掉之後才出現有新版本。
struct UpdateNoticeOverlay: ViewModifier {
    let center: UpdateNoticeCenter
    let style: UpdateNoticeStyle

    func body(content: Content) -> some View {
        content.overlay {
            UpdateNoticeLayer(center: center, style: style)
        }
    }
}

/// 那一層的內容。自己一個 View，center 的狀態一變就重畫。
private struct UpdateNoticeLayer: View {
    let center: UpdateNoticeCenter
    let style: UpdateNoticeStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let notes = center.whatsNew {
                scrim
                UpdateNoticeWhatsNewCard(
                    version: center.config.currentVersion, notes: notes, style: style
                ) {
                    center.closeWhatsNew()
                }
            } else if let release = center.release {
                scrim
                UpdateNoticePromptCard(
                    appName: center.config.appName, release: release, style: style
                ) {
                    center.closePrompt()
                }
            }
        }
        .animation(animation, value: center.whatsNew)
        .animation(animation, value: center.release)
    }

    /// 系統開了「減少動態效果」就不做淡入淡出，直接出現、直接消失
    private var animation: Animation? {
        reduceMotion ? nil : .easeOut(duration: UpdateNoticeMetrics.fadeSeconds)
    }

    /// 暗幕。點暗幕不關卡片：卡片上有明確的按鈕，免得手滑點到旁邊就錯過。
    /// 暗幕會擋住底下的畫面，卡片開著時點不到後面的東西。
    private var scrim: some View {
        style.scrim
            .opacity(UpdateNoticeMetrics.scrimOpacity)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// 「有新版本」提示卡：標題、一句話、前往 App Store、之後再說，右上角可以關。
struct UpdateNoticePromptCard: View {
    let appName: String
    let release: UpdateNoticeRelease
    let style: UpdateNoticeStyle
    let onClose: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: UpdateNoticeMetrics.sectionGap) {
            VStack(alignment: .leading, spacing: UpdateNoticeMetrics.textGap) {
                UpdateNoticeCardHeader(
                    title: UpdateNoticeText.promptTitle, style: style, onClose: onClose
                )
                Text(UpdateNoticeText.promptBody(appName: appName, version: release.version))
                    .font(style.bodyFont)
                    .foregroundStyle(style.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: UpdateNoticeMetrics.textGap) {
                UpdateNoticePrimaryButton(title: UpdateNoticeText.openStore, style: style) {
                    openURL(release.storeURL)
                    onClose()
                }
                .accessibilityIdentifier("update-notice-open-store")
                Button(action: onClose) {
                    Text(UpdateNoticeText.later)
                        .font(style.buttonFont)
                        .foregroundStyle(style.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: UpdateNoticeMetrics.secondaryButtonHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("update-notice-later")
            }
        }
        .updateNoticeCard(style: style)
        .accessibilityIdentifier("update-notice-prompt")
    }
}

/// 「新功能」卡：標題、版本、幾條短句、知道了，右上角可以關。句子多的時候中間那段可以捲。
struct UpdateNoticeWhatsNewCard: View {
    let version: String
    let notes: [String]
    let style: UpdateNoticeStyle
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: UpdateNoticeMetrics.sectionGap) {
            VStack(alignment: .leading, spacing: UpdateNoticeMetrics.textGap) {
                UpdateNoticeCardHeader(
                    title: UpdateNoticeText.whatsNewTitle, style: style, onClose: onClose
                )
                Text(UpdateNoticeText.whatsNewSubtitle(version: version))
                    .font(style.footnoteFont)
                    .foregroundStyle(style.textSecondary)
            }
            // 句子少的時候卡片照內容的高度，句子多到放不下才捲
            ViewThatFits(in: .vertical) {
                noteList
                ScrollView {
                    noteList
                }
            }
            UpdateNoticePrimaryButton(title: UpdateNoticeText.whatsNewDone, style: style, action: onClose)
                .accessibilityIdentifier("update-notice-whats-new-done")
        }
        .updateNoticeCard(style: style)
        .accessibilityIdentifier("update-notice-whats-new")
    }

    private var noteList: some View {
        VStack(alignment: .leading, spacing: UpdateNoticeMetrics.itemGap) {
            ForEach(Array(notes.enumerated()), id: \.offset) { _, note in
                HStack(alignment: .top, spacing: UpdateNoticeMetrics.itemGap) {
                    Circle()
                        .fill(style.accent)
                        .frame(
                            width: UpdateNoticeMetrics.bulletSize,
                            height: UpdateNoticeMetrics.bulletSize
                        )
                        .padding(.top, UpdateNoticeMetrics.bulletTopInset)
                        .accessibilityHidden(true)
                    Text(note)
                        .font(style.bodyFont)
                        .foregroundStyle(style.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 卡片最上面那一列：標題在左，關閉的叉在右。
private struct UpdateNoticeCardHeader: View {
    let title: String
    let style: UpdateNoticeStyle
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: UpdateNoticeMetrics.itemGap) {
            Text(title)
                .font(style.titleFont)
                .foregroundStyle(style.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: UpdateNoticeMetrics.closeIconSize, weight: .semibold))
                    .foregroundStyle(style.textSecondary)
                    .frame(
                        width: UpdateNoticeMetrics.tapTarget, height: UpdateNoticeMetrics.tapTarget
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(UpdateNoticeText.close)
            .accessibilityIdentifier("update-notice-close")
        }
    }
}

/// 整條寬的主按鈕。
private struct UpdateNoticePrimaryButton: View {
    let title: String
    let style: UpdateNoticeStyle
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(style.buttonFont)
                .foregroundStyle(style.onAccent)
                .frame(maxWidth: .infinity)
                .frame(minHeight: UpdateNoticeMetrics.buttonHeight)
                .background(
                    style.accent,
                    in: RoundedRectangle(cornerRadius: UpdateNoticeMetrics.buttonCornerRadius)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension View {
    /// 兩張卡共用的外框：內距、底色、圓角、最寬多寬、離螢幕邊多遠。
    fileprivate func updateNoticeCard(style: UpdateNoticeStyle) -> some View {
        padding(UpdateNoticeMetrics.cardPadding)
            .background(
                style.surface,
                in: RoundedRectangle(cornerRadius: UpdateNoticeMetrics.cardCornerRadius)
            )
            .frame(maxWidth: UpdateNoticeMetrics.cardMaxWidth)
            .padding(UpdateNoticeMetrics.screenMargin)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
    }
}
