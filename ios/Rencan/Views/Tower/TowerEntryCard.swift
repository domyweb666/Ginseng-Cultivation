import RencanCore
import SwiftUI

/// 這一張卡自己的版面常數。
private enum Metrics {
    /// 左邊妖怪小圖的大小
    static let artSize: CGFloat = 48
    /// 卡片的左右內距（跟上面的來源列對齊）與上下內距
    static let horizontalPadding: CGFloat = 16
    static let verticalPadding: CGFloat = 12
    /// 兩行字之間
    static let lineSpacing: CGFloat = 2
}

/// 境界頁上妖怪廚房的入口卡（2026-12-20，放在來源列下面、兩格天數上面）：左邊眼前那隻妖怪的小圖，
/// 中間「妖怪廚房」與一行現況（打到哪一層、每秒打掉多少），有還沒看的離線成果多一行，
/// 點了開戰場。
/// 遊戲層關掉時由境界頁決定不放這張卡。存檔讀不出來時照實寫，點了從第一區重新開始。
struct TowerEntryCard: View {
    @Environment(AppFlow.self) private var flow
    @Environment(TowerCenter.self) private var towers
    let digest: Digest

    var body: some View {
        Button {
            open()
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                TowerArt(code: monster.code, name: monster.name, size: Metrics.artSize)
                lines
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
                    .accessibilityHidden(true)
            }
            .rencanCard(
                verticalPadding: Metrics.verticalPadding,
                horizontalPadding: Metrics.horizontalPadding
            )
            .contentShape(RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("realm-tower-card")
    }

    private var monster: TowerMonster { TowerEngine.monster(of: towers.progress) }

    private var line: String {
        let force = TowerForce(power: TowerPower(digest: digest), progress: towers.progress)
        return TowerText.entryLine(towers.progress, force: force)
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
            Text(TowerText.title)
                .font(RencanType.termBody)
            if towers.issue == .unreadable {
                note(TowerText.unreadable, color: Color.rencan.destructive)
                note(TowerText.unreadableHint, color: Color.rencan.textSecondary)
            } else {
                note(line, color: Color.rencan.textSecondary)
                if towers.hasReturnReport {
                    note(TowerText.entryReturn(towers.pendingRun), color: Color.rencan.strong)
                }
                if towers.issue == .unwritable {
                    note(TowerText.unwritable, color: Color.rencan.destructive)
                }
            }
        }
    }

    private func note(_ text: String, color: Color) -> some View {
        Text(text)
            .font(RencanType.footnote)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 進度讀不出來時，使用者點了才把壞的那一份換成全新的，再開戰場。
    private func open() {
        if towers.issue == .unreadable {
            towers.reset()
        }
        flow.isTowerOpen = true
    }
}
