import Observation
import RencanCore
import SwiftUI

/// 底部的小提示（網頁版的 toast）。同一句話連出兩次也要重新計時，所以帶一個 id。
struct Toast: Equatable, Identifiable {
    let id = UUID()
    let text: String
}

/// 三頁共用的流程狀態：彈出哪張表單、小提示、全螢幕慶祝、剛刪掉可以復原的那筆。
/// 每一頁都會觸發也都要看得到，所以放在一個共用物件裡從 environment 注入（規矩檔第 1 節）。
@MainActor
@Observable
final class AppFlow {
    enum Sheet: Identifiable {
        case liftForm
        case measurementForm
        case editLift(LiftRecord)
        case moveDetail(MoveKey)
        /// 修煉卡：分享出去的那張圖（2026-11-19 加，從境界頁、分析頁右上角打開）
        case shareCard
        /// 所有成就、一張成就的詳情（2026-12-10 加，從設定頁入口卡與拿到時的橫幅打開）。
        /// 2026-12-15 早上成就曾經自己一頁，同一天多米改成分頁列那格換週報、成就回到設定頁的入口卡。
        case achievements
        case achievement(String)
        /// 週報（2026-12-22 從分頁列搬來，從境界頁的入口卡打開）
        case weekly

        var id: String {
            switch self {
            case .liftForm:
                return "liftForm"
            case .measurementForm:
                return "measurementForm"
            case .editLift(let record):
                return "edit-" + record.uid
            case .moveDetail(let key):
                return "move-" + key.rawValue
            case .shareCard:
                return "shareCard"
            case .achievements:
                return "achievements"
            case .achievement(let code):
                return "achievement-" + code
            case .weekly:
                return "weekly"
            }
        }
    }

    var page: RencanPage = .realm
    var sheet: Sheet?
    /// 遊戲層的全螢幕裡現在是哪一頁
    enum TowerPlace {
        case garden
        case fight
    }

    /// 遊戲層開著（全螢幕）。
    var isTowerOpen = false
    var towerPlace = TowerPlace.garden
    /// 從戰場按了「去睡覺」：園子出現時先播鑽進土裡，播完由 GardenView 設回 false。
    var wantsDive = false
    /// 在園子或戰場按了「記修煉」：全螢幕收完再開記一筆的表單，兩個不能同時疊。
    private var wantsLogAfterTower = false
    /// 表單收掉、慶祝放完就打開遊戲層：從那裡來記的（存好或取消都回去），或這一筆拿到了大招。
    private var returnsToTower = false
    /// 遊戲層蓋著，或正要打開。成就的橫幅這時候先不出，不然會被蓋掉。
    var isTowerShowing: Bool { isTowerOpen || returnsToTower }
    var toast: Toast?
    var celebration: Celebration?
    var undo: LiftSnapshot?

    /// 小提示停留秒數（網頁版 2.6 秒）。
    static let toastSeconds: Double = 2.6
    /// 慶祝畫面自動關閉秒數（網頁版 4.5 秒）。
    static let celebrationSeconds: Double = 4.5
    /// 刪除後可以復原的秒數。
    static let undoSeconds: Double = 5

    func openGarden() {
        towerPlace = .garden
        isTowerOpen = true
    }

    func openFight() {
        towerPlace = .fight
        isTowerOpen = true
    }

    /// 戰場上按了「去睡覺」。
    func goToSleep() {
        towerPlace = .garden
        wantsDive = true
    }

    func closeTower() {
        isTowerOpen = false
    }

    /// 記完一筆、拿到了大招。
    func fightAfterLog() {
        towerPlace = .fight
        returnsToTower = true
    }

    func openLogAfterTower() {
        wantsLogAfterTower = true
        isTowerOpen = false
    }

    /// 全螢幕收完了。鑽進土裡播到一半就離開的，下次打開不再補播。
    func towerDidClose() {
        wantsDive = false
        guard wantsLogAfterTower else { return }
        wantsLogAfterTower = false
        returnsToTower = true
        sheet = .liftForm
    }

    /// 表單收完、慶祝關掉時各叫一次：放完慶祝才打開。
    func returnToTowerIfNeeded() {
        guard returnsToTower, sheet == nil, celebration == nil else { return }
        returnsToTower = false
        isTowerOpen = true
    }

    func showToast(_ text: String) {
        toast = Toast(text: text)
    }

    /// 存檔或讀取出錯時給使用者看的那句話。
    func showError(_ error: Error) {
        if let health = error as? HealthError {
            toast = Toast(text: health.message)
            return
        }
        toast = Toast(text: RencanError.message(for: error))
    }
}

extension Task where Success == Never, Failure == Never {
    /// 等幾秒。中途被取消（畫面換了、同一個計時重新開始）回 false。
    static func pause(seconds: Double) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(seconds))
            return true
        } catch {
            return false
        }
    }
}
