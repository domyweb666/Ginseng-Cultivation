import XCTest

@testable import UpdateNoticeLogic

/// 查詢網址怎麼組、App Store 的回應怎麼讀。
final class UpdateNoticeLookupTests: XCTestCase {
    private func parse(_ json: String) -> UpdateNoticeRelease? {
        UpdateNoticeLookup.parse(Data(json.utf8), country: "tw")
    }

    func test查詢網址只帶bundleId和國家() {
        let url = UpdateNoticeLookup.url(bundleId: "org.domyweb.rencan", country: "tw")
        XCTAssertEqual(
            url?.absoluteString, "https://itunes.apple.com/lookup?bundleId=org.domyweb.rencan&country=tw")
    }

    func test讀得到版本與頁面() {
        let release = parse(
            #"{"resultCount":1,"results":[{"version":"1.3.0","trackId":123,"trackViewUrl":"https://apps.apple.com/tw/app/x/id123?uo=4"}]}"#
        )
        XCTAssertEqual(release?.version, "1.3.0")
        XCTAssertEqual(release?.storeURL.absoluteString, "https://apps.apple.com/tw/app/x/id123?uo=4")
    }

    func test沒有頁面網址就用trackId組() {
        let release = parse(#"{"resultCount":1,"results":[{"version":"1.3","trackId":123}]}"#)
        XCTAssertEqual(release?.storeURL.absoluteString, "https://apps.apple.com/tw/app/id123")
    }

    func test頁面網址不是Apple的就不用它() {
        let release = parse(
            #"{"resultCount":1,"results":[{"version":"1.3","trackId":123,"trackViewUrl":"https://example.com/apple.com"}]}"#
        )
        XCTAssertEqual(release?.storeURL.absoluteString, "https://apps.apple.com/tw/app/id123")
        XCTAssertNil(
            parse(#"{"resultCount":1,"results":[{"version":"1.3","trackViewUrl":"http://apps.apple.com/x"}]}"#))
        XCTAssertFalse(UpdateNoticeLookup.isAppleStore(URL(fileURLWithPath: "/tmp/apple.com")))
    }

    func test還沒上架當作沒有新版本() {
        XCTAssertNil(parse(#"{"resultCount":0,"results":[]}"#))
    }

    func test回應讀不懂就當作沒查到() {
        XCTAssertNil(parse(""))
        XCTAssertNil(parse("<html>503</html>"))
        XCTAssertNil(parse(#"{"resultCount":1}"#))
        XCTAssertNil(parse(#"{"resultCount":1,"results":[{"trackId":123}]}"#))
        XCTAssertNil(parse(#"{"resultCount":1,"results":[{"version":"beta","trackId":123}]}"#))
        XCTAssertNil(parse(#"{"resultCount":1,"results":[{"version":"1.3"}]}"#))
    }
}
