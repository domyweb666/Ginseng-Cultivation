import XCTest

@testable import UpdateNoticeLogic

/// 版本號逐段比數字（交接驗收：1.10 > 1.9、1.2 = 1.2.0、1.2.1 > 1.2、2.0 > 1.99）。
final class UpdateNoticeVersionTests: XCTestCase {
    func test逐段比數字不是比字串() {
        XCTAssertEqual(UpdateNoticeVersion.compare("1.10", "1.9"), .orderedDescending)
        XCTAssertEqual(UpdateNoticeVersion.compare("1.9", "1.10"), .orderedAscending)
        XCTAssertTrue(UpdateNoticeVersion.isNewer("1.10", than: "1.9"))
        XCTAssertFalse(UpdateNoticeVersion.isNewer("1.9", than: "1.10"))
    }

    func test缺的段當零() {
        XCTAssertEqual(UpdateNoticeVersion.compare("1.2", "1.2.0"), .orderedSame)
        XCTAssertEqual(UpdateNoticeVersion.compare("1.2.0", "1.2"), .orderedSame)
        XCTAssertFalse(UpdateNoticeVersion.isNewer("1.2.0", than: "1.2"))
        XCTAssertTrue(UpdateNoticeVersion.isNewer("1.2.1", than: "1.2"))
    }

    func test前面的段比後面的段重() {
        XCTAssertTrue(UpdateNoticeVersion.isNewer("2.0", than: "1.99"))
        XCTAssertFalse(UpdateNoticeVersion.isNewer("1.99", than: "2.0"))
        XCTAssertTrue(UpdateNoticeVersion.isNewer("1.3.0", than: "1.2.9"))
    }

    func test同一版不算新() {
        XCTAssertFalse(UpdateNoticeVersion.isNewer("1.2", than: "1.2"))
        XCTAssertEqual(UpdateNoticeVersion.compare("01.2", "1.2"), .orderedSame)
    }

    func test有一段不是數字就比不了也不提示() {
        for bad in ["", "1.2b", "1..2", "1.2.", ".1", "v1.2", "1.-2", "1.+2", "１.２", "1 .2"] {
            XCTAssertNil(UpdateNoticeVersion.parts(bad), "「\(bad)」不該拆得出來")
            XCTAssertNil(UpdateNoticeVersion.compare(bad, "1.0"))
            XCTAssertFalse(UpdateNoticeVersion.isNewer(bad, than: "1.0"))
            XCTAssertFalse(UpdateNoticeVersion.isNewer("9.9", than: bad))
        }
    }

    func test數字大到放不下也當作比不了() {
        XCTAssertNil(UpdateNoticeVersion.parts("1.99999999999999999999999999"))
    }

    func test高一版是最後一段加一() {
        XCTAssertEqual(UpdateNoticeVersion.next(after: "1.2"), "1.3")
        XCTAssertEqual(UpdateNoticeVersion.next(after: "1.9"), "1.10")
        XCTAssertEqual(UpdateNoticeVersion.next(after: "2.0.5"), "2.0.6")
        XCTAssertNil(UpdateNoticeVersion.next(after: ""))
    }
}
