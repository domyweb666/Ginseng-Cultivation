import Foundation

/// 真的去問 App Store 的那一下。整個模組只有這裡連網，只連 itunes.apple.com。
enum UpdateNoticeFetch {
    /// 等多久算逾時
    private static let timeoutSeconds: TimeInterval = 10
    private static let okStatus = 200

    /// 查最新版本。沒網路、逾時、狀態碼不是 200、回應讀不懂，一律回 nil，不丟錯、不重試。
    static func latestRelease(bundleId: String, country: String) async -> UpdateNoticeRelease? {
        guard let url = UpdateNoticeLookup.url(bundleId: bundleId, country: country) else {
            return nil
        }
        // 不吃快取：昨天查到的舊版本號不能拿來當今天的答案
        let request = URLRequest(
            url: url, cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: UpdateNoticeFetch.timeoutSeconds
        )
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return nil
            }
            guard http.statusCode == UpdateNoticeFetch.okStatus else {
                return nil
            }
            return UpdateNoticeLookup.parse(data, country: country)
        } catch {
            // 查不到就算了，下次（明天）啟動再查。更新提示不是正事，不顯示錯誤
            return nil
        }
    }
}
