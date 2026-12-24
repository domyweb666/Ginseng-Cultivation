import Foundation

/// 更新完第一次打開時「新功能」頁上的字。每次發版改這個檔，只要改下面 text 那一大段。
///
/// 怎麼加新的一版：
///   1. 在 text 裡加一段。第一行寫「# 版本號」（跟 Xcode 的 MARKETING_VERSION 一樣，例如 # 1.3），
///      下面一行一句，一句講一件事，三到五句就好。段與段之間空一行。
///   2. 舊版本的那幾段可以留著，不會再顯示。
///   3. 這一版不想跳「新功能」頁，就不要加那一段。
///
/// 全新安裝的人不會看到這一頁；只有從舊版更新上來的人，更新後第一次打開看到一次。
enum WhatsNewNotes {
    static let text = """
        # 1.2
        底下那一排換了：中間的加號記一筆，右邊多一格園子。
        境界頁多了週報，每週一會出一份，告訴你上一週練了哪幾天、哪一門破了紀錄。
        功法雷達分成健身房、居家兩張。
        記重量時槓片會一片一片疊上槓，快破紀錄時槓會彎一下。
        練完那天，土裡會種下一隻小人蔘。隔天早上 5 點以後打開園子，把牠拔出來。
        練腿長大腿蔘，練推長胸肌蔘，長什麼看你練哪裡。偶爾會拔到偷睡在土裡的小怪。
        破紀錄那天，長出來的一定是金的。
        拔到重複的，那一種會多長幾年。每個月量一次體重體脂，也會多長一些。
        記完一筆直接去打關主。練幾組就有幾發大招，一天最多 12 發，放著不會過期。
        關主有怕的部位，打中一發算兩發。今天打不完，下次練完接著打。
        每一區打贏第一隻關主，會拿到一種新的土，長出來的又不一樣。太久沒拿到，拔的時候也會挖到。
        不想玩的話，在設定頁把園子關掉。
        設定頁可以寫意見給多米，也可以關掉新版本的提醒。
        """

    /// 一段開頭那一行的記號
    private static let versionMark = "#"

    /// 把上面那一大段拆成「版本號對幾句話」。
    static var byVersion: [String: [String]] {
        var notes: [String: [String]] = [:]
        var version: String?
        for rawLine in text.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix(versionMark) {
                version = line.dropFirst(versionMark.count).trimmingCharacters(in: .whitespaces)
                continue
            }
            guard let version, !line.isEmpty else { continue }
            notes[version, default: []].append(line)
        }
        return notes
    }
}
