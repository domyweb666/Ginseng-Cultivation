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
        底下那一排換了：中間的加號記一筆，旁邊是妖怪廚房。
        境界頁多了週報，每週一出，寫上一週練了哪幾天、哪一門破了紀錄。
        功法雷達分成健身房、居家兩張。
        記重量時槓片會一片一片疊上槓，快破紀錄時槓會彎一下。
        妖怪廚房：人蔘精自己打妖怪，關掉 app 也會繼續打。不想玩可以在設定頁關掉。
        六個境界的人蔘精打法都不一樣，揮拳、潑茶、砍木劍都有。
        練幾組就有幾發大招，一天最多 12 發，放著不會過期。十九門功法各有一招。
        關主只怕大招，打中牠怕的那一排，一發抵兩發。血不會補回去，今天打不完，下次練完再接著打。
        打妖怪拿的靈石可以換洞府的擺設。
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
