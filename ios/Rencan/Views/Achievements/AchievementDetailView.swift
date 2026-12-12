import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 大印章
    static let sealSize: CGFloat = 140
    /// 印章與名稱之間、名稱下面幾行之間
    static let blockSpacing: CGFloat = 20
    static let lineSpacing: CGFloat = 8
    /// 內容離上面的關閉列多遠
    static let topPadding: CGFloat = 24
}

/// 一張成就的詳情（彈出表單）：大印章、名稱、類別、條件、拿到那天或走了幾成。
/// 拿到的點開就算看過，「新」與分頁列的小紅點跟著消掉。
/// 從入口卡、橫幅打開時掛在三頁那層的表單；從成就頁打開時疊在成就頁上面，所以關閉用 dismiss，
/// 不動 flow.sheet（動了會連成就頁一起關掉）。
struct AchievementDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreService.self) private var store
    @Environment(AchievementCenter.self) private var achievements
    let code: String
    let digest: Digest

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
                    .padding(.horizontal, RencanLayout.screenMargin)
                    .padding(.top, Metrics.topPadding)
                    .padding(.bottom, RencanLayout.sectionSpacing)
            }
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// 左上「關閉」，長相跟其他表單的 SheetHeader 一樣。
    private var header: some View {
        HStack {
            Button("關閉") {
                dismiss()
            }
            .font(RencanType.body)
            .foregroundStyle(Color.rencan.strong)
            .frame(minHeight: RencanLayout.tapTarget)
            Spacer()
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.sectionSpacing)
    }

    private var statusResult: Result<AchievementStatus?, Error> {
        Result { try achievements.report(for: digest, revision: store.revision).status(code: code) }
    }

    @ViewBuilder private var content: some View {
        switch statusResult {
        case .success(let status):
            if let status {
                detail(status)
            } else {
                // 代號對不到（例如之後拿掉了一張）：照實說，不顯示空白頁。
                message("找不到這張成就")
            }
        case .failure(let error):
            message(RencanError.message(for: error))
        }
    }

    private func detail(_ status: AchievementStatus) -> some View {
        VStack(spacing: Metrics.blockSpacing) {
            AchievementSeal(status: status, size: Metrics.sealSize)
                .stickerShowcase(isEarned: status.isEarned, seed: status.achievement.code)
            VStack(spacing: Metrics.lineSpacing) {
                Text(AchievementText.shownName(status))
                    .font(RencanType.realmName)
                    .accessibilityAddTraits(.isHeader)
                RencanChip(text: status.achievement.category.title)
                Text(AchievementText.shownCondition(status))
                    .font(RencanType.body)
                    .foregroundStyle(Color.rencan.textSecondary)
                Text(AchievementText.progressLine(status, today: digest.today))
                    .font(RencanType.headline)
                    .foregroundStyle(Color.rencan.strong)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("achievement-detail")
        .onAppear {
            if status.isEarned {
                achievements.markSeen(code)
            }
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(RencanType.subheadline)
            .foregroundStyle(Color.rencan.textSecondary)
            .frame(maxWidth: .infinity)
    }
}
