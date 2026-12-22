import Foundation

/// App Store 上查到的最新版本。
struct UpdateNoticeRelease: Equatable, Sendable {
    let version: String
    /// App Store 上這款 app 的頁面
    let storeURL: URL
}

/// iTunes Lookup API 的網址怎麼組、回應怎麼讀。只用 Foundation、不發請求，
/// Linux 上也能跑測試（ios/Package.swift）；真的去連網的是 UpdateNoticeFetch.swift。
enum UpdateNoticeLookup {
    /// 查詢網址：https://itunes.apple.com/lookup?bundleId=…&country=…
    /// 只帶 bundle id 和國家，沒有任何使用者的資料。
    static func url(bundleId: String, country: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"
        components.path = "/lookup"
        components.queryItems = [
            URLQueryItem(name: "bundleId", value: bundleId),
            URLQueryItem(name: "country", value: country),
        ]
        return components.url
    }

    /// 讀回應。resultCount 是 0（還沒上架、這一區沒有）、格式不對、沒有版本號、
    /// 版本號不是數字、網址不是 Apple 的，一律回 nil，當作沒有新版本。
    static func parse(_ data: Data, country: String) -> UpdateNoticeRelease? {
        let response: Response
        do {
            response = try JSONDecoder().decode(Response.self, from: data)
        } catch {
            // 格式不對就當作沒查到。更新提示不是正事，不拿錯誤去吵使用者
            return nil
        }
        guard response.resultCount > 0, let item = response.results.first else {
            return nil
        }
        guard let version = item.version, UpdateNoticeVersion.parts(version) != nil else {
            return nil
        }
        guard let storeURL = storeURL(for: item, country: country) else {
            return nil
        }
        return UpdateNoticeRelease(version: version, storeURL: storeURL)
    }

    /// 先用回應給的 trackViewUrl；沒有、或不是 Apple 的 https 網址，改用 trackId 自己組。
    private static func storeURL(for item: Item, country: String) -> URL? {
        if let text = item.trackViewUrl, let url = URL(string: text), isAppleStore(url) {
            return url
        }
        guard let trackId = item.trackId, trackId > 0 else {
            return nil
        }
        return URL(string: "https://apps.apple.com/" + country + "/app/id" + String(trackId))
    }

    /// 外面來的網址不直接信：只開 https 的 apple.com 底下的頁面。
    static func isAppleStore(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased() else {
            return false
        }
        return host == "apple.com" || host.hasSuffix(".apple.com")
    }

    private struct Response: Decodable {
        let resultCount: Int
        let results: [Item]
    }

    private struct Item: Decodable {
        let version: String?
        let trackViewUrl: String?
        let trackId: Int?
    }
}
