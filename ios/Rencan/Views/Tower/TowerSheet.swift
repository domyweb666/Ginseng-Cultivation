import CoreGraphics
import Foundation
import ImageIO
import UIKit

/// 一張拼圖切成的逐格圖：每格一樣大的正方形，一列一列排，去背 WebP。
/// 切出來的每一格共用同一張解開的點陣圖，不會多佔記憶體；沒人拿著就整張放掉。
struct TowerSheet {
    /// 拼圖怎麼排：檔名（不含副檔名）、一列幾格、每格幾像素、共幾格。
    struct Layout {
        let name: String
        let columns: Int
        let side: Int
        let count: Int
    }

    private static let fileExtension = "webp"

    let frames: [UIImage]

    /// 讀檔、解開、切好。不掛在主執行緒上，解一張大圖不會卡住畫面。
    /// 沒有檔案、尺寸比說好的小，都回 nil，由畫面決定拿什麼頂著。
    static func load(_ layout: Layout) async -> TowerSheet? {
        guard let url = Bundle.main.url(forResource: layout.name, withExtension: fileExtension),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        else { return nil }
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard !Task.isCancelled, let sheet = CGImageSourceCreateImageAtIndex(source, 0, options)
        else { return nil }
        let frames = (0..<layout.count).compactMap { index in
            cut(sheet, column: index % layout.columns, row: index / layout.columns, layout.side)
        }
        return frames.count == layout.count ? TowerSheet(frames: frames) : nil
    }

    private static func cut(_ sheet: CGImage, column: Int, row: Int, _ side: Int) -> UIImage? {
        let area = CGRect(x: column * side, y: row * side, width: side, height: side)
        let whole = CGRect(x: 0, y: 0, width: sheet.width, height: sheet.height)
        guard whole.contains(area) else { return nil }
        return sheet.cropping(to: area).map { UIImage(cgImage: $0) }
    }
}
