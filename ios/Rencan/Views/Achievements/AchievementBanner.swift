import RencanCore
import SwiftUI

/// 橫幅上的小貼紙。
private enum Metrics {
    static let sealSize: CGFloat = 40
}

/// 拿到新成就時從上面滑下來的一條（2026-12-10；12-13 照豆鍵換成深棕底、奶油字、小貼紙）：小貼紙加「拿到成就：名稱」，
/// 一次拿到好幾張合成一條「拿到 3 張成就」。幾秒後自己收；不發通知、不蓋整頁、不震動。
/// 點一張的那條看那張的詳情，點好幾張的那條看所有成就。
/// 什麼時候出由 PagesView 決定（存完一筆、回到前景，而且全螢幕慶祝已經收掉）。
struct AchievementBanner: View {
    @Environment(AppFlow.self) private var flow
    @Environment(AchievementCenter.self) private var achievements
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack {
            if let content = achievements.banner {
                bar(content)
                    .transition(entrance)
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .animation(.easeOut(duration: RencanLayout.fadeSeconds), value: achievements.banner)
        .task(id: achievements.banner) {
            guard achievements.banner != nil,
                await Task.pause(seconds: AchievementCenter.bannerSeconds)
            else { return }
            achievements.banner = nil
        }
    }

    /// 從上面滑下來；開了減少動態效果就只淡入。
    private var entrance: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }

    private func bar(_ content: AchievementBannerContent) -> some View {
        let title = AchievementText.bannerTitle(content.statuses)
        return Button {
            open(content)
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                if let first = content.statuses.first {
                    AchievementSeal(status: first, size: Metrics.sealSize)
                }
                Text(title)
                    .font(RencanType.callout)
                    .foregroundStyle(Color.rencan.achievementCream)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.achievementCreamTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, RencanLayout.cardPadding)
            .padding(.vertical, RencanLayout.itemSpacing)
            .background(
                Color.rencan.achievementBackground,
                in: RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius)
            )
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.buttonCornerRadius))
        }
        .buttonStyle(AchievementPressStyle())
        .accessibilityLabel(title)
        .accessibilityHint("點兩下看詳情")
        .accessibilityIdentifier("achievement-banner")
    }

    private func open(_ content: AchievementBannerContent) {
        achievements.banner = nil
        guard content.statuses.count == 1, let only = content.statuses.first else {
            withAnimation { flow.page = .achievements }
            return
        }
        flow.sheet = .achievement(only.achievement.code)
    }
}
