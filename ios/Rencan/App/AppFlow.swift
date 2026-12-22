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
    /// 妖怪廚房的戰場開著（全螢幕，從分頁列打開）。
    var isTowerOpen = false
    /// 在戰場上按了「記修煉」：戰場收完再開記一筆的表單，兩個不能同時疊。
    private var wantsLogAfterTower = false
    /// 這一筆是從戰場記的：表單收掉（存好或取消）就回戰場。
    private var returnsToTower = false
    var toast: Toast?
    var celebration: Celebration?
    var undo: LiftSnapshot?

    /// 小提示停留秒數（網頁版 2.6 秒）。
    static let toastSeconds: Double = 2.6
    /// 慶祝畫面自動關閉秒數（網頁版 4.5 秒）。
    static let celebrationSeconds: Double = 4.5
    /// 刪除後可以復原的秒數。
    static let undoSeconds: Double = 5

    func openLogAfterTower() {
        wantsLogAfterTower = true
        isTowerOpen = false
    }

    /// 戰場收完了。
    func towerDidClose() {
        guard wantsLogAfterTower else { return }
        wantsLogAfterTower = false
        returnsToTower = true
        sheet = .liftForm
    }

    /// 表單收完、慶祝關掉時各叫一次：從戰場記的那一筆，放完慶祝才回戰場。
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
