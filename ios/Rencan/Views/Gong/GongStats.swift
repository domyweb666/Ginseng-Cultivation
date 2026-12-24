import RencanCore
import SwiftUI

/// 分析頁第二層「功法」雷達下面的三格（畫布 AnalysisGong；2026-12-09 改版 A 從最上面移到雷達下面）：
/// 累計修煉、這個月、練到大成幾門。
struct GongStats: View {
    let digest: Digest

    var body: some View {
        StatPanel {
            StatCell(value: String(digest.trainDays), unit: "天", caption: "累計修煉")
            StatCell(value: String(digest.monthCount), unit: "天", caption: "這個月")
            StatCell(value: String(digest.accomplishedCount), unit: "門", caption: "練到大成")
        }
    }
}
