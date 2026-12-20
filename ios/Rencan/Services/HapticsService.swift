import UIKit
import VeggieKit

/// 觸覺回饋：慶祝時震一下（success），記下一筆時輕點一下（light）。
/// 2026-12-20 手感層多三種：次數、組數走一格的「咔」（tick）、槓片滑上槓沉沉的一下（plate）、
/// 破紀錄重重的一下（heavy，只留給破紀錄）。一個動作最多叫其中一個。
/// 設定頁「一般」區的「觸覺回饋」關掉時全部不震（蔬菜家族共用規格，2026-11-19 加）。
/// 模擬器沒有震動馬達，這些呼叫在模擬器上不會有反應，手感只能在真機驗。
@MainActor
enum HapticsService {
    static func success() {
        guard VeggieHaptics.isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func light() {
        guard VeggieHaptics.isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func tick() {
        guard VeggieHaptics.isEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func plate() {
        guard VeggieHaptics.isEnabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        guard VeggieHaptics.isEnabled else { return }
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
}
