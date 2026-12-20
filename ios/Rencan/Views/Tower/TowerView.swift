import RencanCore
import SwiftUI

/// 這一頁自己的版面常數。
private enum Metrics {
    /// 開著的時候幾秒結算一次，血條才會動
    static let tickSeconds: Double = 1
    /// 等這張表單升上來，再疊「閉關歸來」
    static let returnDelaySeconds: Double = 0.6
    /// 靈石那一列的左右內距（跟境界頁來源列、設定頁的卡同一個數字）
    static let rowInset: CGFloat = 16
}

/// 爬塔主畫面上再疊一層的三張表單。
private enum TowerPanel: String, Identifiable {
    case lineup
    case shop
    case returned

    var id: String { rawValue }
}

/// 爬塔主畫面（彈出表單，2026-12-20，照畫板 V2RencanTower 的資訊排法）：第幾區與現在的境界、
/// 十格進度加一個鎖、戰鬥場景、攻擊與同門助戰、現在在做什麼（清層、打關主、卡在關主前還差多少）、
/// 靈石與洞府入口，底下兩顆鈕：配招式、記修煉。
/// 開著的時候每秒結算一次；打多快、還差多少都是 RencanCore 算的（TowerReporter），這裡只排版。
/// 有還沒看的閉關成果，打開時先疊「閉關歸來」。這一頁不震動。
struct TowerView: View {
    @Environment(AppFlow.self) private var flow
    @Environment(TowerCenter.self) private var towers
    let digest: Digest
    @State private var panel: TowerPanel?
    /// 正在看的那一份閉關成果；收下或滑掉就清掉。
    @State private var shownRun: TowerRun?
    @State private var tick = 0

    var body: some View {
        let power = TowerPower(digest: digest, loadout: towers.loadout)
        let scene = TowerReporter.scene(towers.progress, power: power)
        VStack(spacing: 0) {
            SheetHeader(title: TowerText.title, dismissLabel: TowerText.close)
            ScrollView {
                VStack(alignment: .leading, spacing: RencanLayout.groupSpacing) {
                    zoneHeader(scene)
                    floorBar(scene)
                    TowerSceneView(
                        scene: scene, realmIndex: realmIndex, tick: tick,
                        ownedDecor: towers.progress.ownedDecor
                    )
                    stats(power)
                    statusCard(scene, power: power)
                    shopRow
                    Text(TowerText.footnote)
                        .font(RencanType.footnote)
                        .foregroundStyle(Color.rencan.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, RencanLayout.screenMargin)
                .padding(.bottom, RencanLayout.sectionSpacing)
            }
            buttons
        }
        .background(Color.rencan.canvas.ignoresSafeArea())
        .presentationDetents([.large])
        .sheet(item: $panel, onDismiss: panelClosed) { panel in
            panelContent(panel)
                .presentationDragIndicator(.visible)
        }
        .task {
            await runClock()
        }
    }

    private var realmIndex: Int? {
        digest.realm?.standing.realmIndex
    }

    /// 打開先把離開的這段時間算完；有夠久的閉關成果就疊「閉關歸來」。之後每秒結算一次。
    /// 跑自動測試時不跳秒：畫面一直在變，XCUITest 每個動作前等 app 閒下來會等很久，截圖也每次不一樣。
    private func runClock() async {
        towers.settle(digest: digest, now: Date())
        if towers.hasReturnReport, await Task.pause(seconds: Metrics.returnDelaySeconds) {
            shownRun = towers.pendingRun
            panel = .returned
        }
        guard !UITestSupport.isUITest else { return }
        while await Task.pause(seconds: Metrics.tickSeconds) {
            towers.settle(digest: digest, now: Date(), isWatching: true)
            tick += 1
        }
    }

    /// 疊上去的表單收掉了。「閉關歸來」不管是按收下還是往下滑掉，都算看過。
    private func panelClosed() {
        guard shownRun != nil else { return }
        shownRun = nil
        towers.collectReturn()
    }

    @ViewBuilder
    private func panelContent(_ panel: TowerPanel) -> some View {
        switch panel {
        case .lineup:
            TowerLineupView(digest: digest)
        case .shop:
            TowerShopView()
        case .returned:
            TowerReturnView(digest: digest, run: shownRun ?? towers.pendingRun)
        }
    }

    /// 「第 3 區・砧板台」，右邊是現在的境界。
    private func zoneHeader(_ scene: TowerScene) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: RencanLayout.groupSpacing) {
            Text(TowerText.zoneTitle(scene.zone))
                .font(RencanType.realmHeader)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("tower-zone")
            Spacer(minLength: 0)
            if let realm = digest.realm {
                Text(realm.standing.label)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
    }

    /// 這一區十層清了幾層，最右邊的鎖是關主（六區都打完才開）。
    private func floorBar(_ scene: TowerScene) -> some View {
        HStack(spacing: RencanLayout.itemSpacing) {
            SegmentBar(
                total: TowerTables.floorsPerZone, filled: scene.clearedFloors,
                fillColor: Color.rencan.strong
            )
            Image(systemName: scene.phase == .finished ? "lock.open.fill" : "lock.fill")
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TowerText.floorsSpoken(scene))
    }

    private func stats(_ power: TowerPower) -> some View {
        StatPanel {
            StatCell(
                value: TowerText.number(power.attack), unit: "", caption: TowerText.attackCaption
            )
            StatCell(value: digest.sect.title, unit: "", caption: TowerText.sectCaption)
        }
    }

    /// 現在在做什麼：清層還要多久、關主戰、卡在關主前還差多少、六區都打完了。
    private func statusCard(_ scene: TowerScene, power: TowerPower) -> some View {
        let hint = TowerReporter.gateHint(towers.progress, digest: digest)
        let floorSeconds = TowerReporter.floorSecondsLeft(towers.progress, power: power)
        return VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            Text(TowerText.statusTitle(scene, hint: hint))
                .font(RencanType.headline)
            Text(TowerText.statusBody(scene, hint: hint, floorSeconds: floorSeconds))
                .font(RencanType.subheadline)
                .foregroundStyle(Color.rencan.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .rencanCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("tower-status")
    }

    /// 靈石有幾顆，點了進洞府。
    private var shopRow: some View {
        Button {
            panel = .shop
        } label: {
            HStack(spacing: RencanLayout.groupSpacing) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Color.rencan.accent)
                    .accessibilityHidden(true)
                Text(TowerText.stones(towers.progress.stones))
                    .font(RencanType.body)
                Spacer(minLength: RencanLayout.itemSpacing)
                Text(TowerText.shopTitle)
                    .font(RencanType.callout)
                    .foregroundStyle(Color.rencan.strong)
                Image(systemName: "chevron.right")
                    .font(RencanType.footnote.weight(.semibold))
                    .foregroundStyle(Color.rencan.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Metrics.rowInset)
            .frame(minHeight: RencanLayout.rowHeight)
            .background(
                Color.rencan.surface,
                in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tower-shop-row")
    }

    /// 底下兩顆：配招式（次要）、記修煉（主要，收掉這張表單換成記一筆）。
    private var buttons: some View {
        HStack(spacing: RencanLayout.groupSpacing) {
            Button {
                panel = .lineup
            } label: {
                Text(TowerText.lineupButton)
                    .frame(minHeight: RencanLayout.buttonHeight)
            }
            .buttonStyle(RencanSecondaryButtonStyle())
            .accessibilityIdentifier("tower-lineup-button")
            Button(TowerText.logButton) {
                flow.sheet = .liftForm
            }
            .buttonStyle(RencanPrimaryButtonStyle())
            .accessibilityIdentifier("tower-log-button")
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.vertical, RencanLayout.groupSpacing)
    }
}

/// 疊在爬塔主畫面上的表單（配招式、洞府）最上面那一列：左邊「關閉」、中間標題。
/// 跟 SheetHeader 同一個長相，但只收掉自己這一層，不動 flow.sheet（動了會連爬塔主畫面一起關掉）。
struct TowerPanelHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String

    var body: some View {
        ZStack {
            Text(title)
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button(TowerText.close) {
                    dismiss()
                }
                .font(RencanType.body)
                .foregroundStyle(Color.rencan.strong)
                .frame(minHeight: RencanLayout.tapTarget)
                .accessibilityIdentifier("tower-panel-close")
                Spacer()
            }
        }
        .padding(.horizontal, RencanLayout.screenMargin)
        .padding(.top, RencanLayout.sectionSpacing)
        .padding(.bottom, RencanLayout.itemSpacing)
    }
}
