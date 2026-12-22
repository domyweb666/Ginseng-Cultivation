import XCTest

@testable import UpdateNoticeLogic

/// 今天要不要查、這一版要不要提示、要不要顯示新功能。
final class UpdateNoticeRulesTests: XCTestCase {
    private let notes = ["1.2": ["第一句", "第二句"], "1.3": [], "1.4": ["  ", ""]]

    func test同一天只查一次隔天再查() {
        XCTAssertTrue(UpdateNoticeRules.shouldCheck(isEnabled: true, today: "2026-12-20", lastCheckDay: nil))
        XCTAssertFalse(
            UpdateNoticeRules.shouldCheck(isEnabled: true, today: "2026-12-20", lastCheckDay: "2026-12-20"))
        XCTAssertTrue(
            UpdateNoticeRules.shouldCheck(isEnabled: true, today: "2026-12-21", lastCheckDay: "2026-12-20"))
    }

    func test開關關掉就不查() {
        XCTAssertFalse(UpdateNoticeRules.shouldCheck(isEnabled: false, today: "2026-12-20", lastCheckDay: nil))
    }

    func test日曆日照傳進來的時區算() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Taipei"))
        // 2026-12-19 16:30 UTC 是台北 12 月 20 日 00:30
        let date = Date(timeIntervalSince1970: 1_797_697_800)
        XCTAssertEqual(UpdateNoticeRules.dayStamp(date, calendar: calendar), "2026-12-20")
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        XCTAssertEqual(UpdateNoticeRules.dayStamp(date, calendar: calendar), "2026-12-19")
    }

    func test比現在新而且沒提示過才提示() {
        XCTAssertTrue(UpdateNoticeRules.shouldPrompt(latest: "1.3", current: "1.2", lastPrompted: nil))
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "1.2", current: "1.2", lastPrompted: nil))
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "1.1", current: "1.2", lastPrompted: nil))
    }

    func test同一版只提示一次有更新的才再提示() {
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "1.3", current: "1.2", lastPrompted: "1.3"))
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "1.3.0", current: "1.2", lastPrompted: "1.3"))
        XCTAssertTrue(UpdateNoticeRules.shouldPrompt(latest: "1.4", current: "1.2", lastPrompted: "1.3"))
    }

    func test版本號讀不懂就不提示() {
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "abc", current: "1.2", lastPrompted: nil))
        XCTAssertFalse(UpdateNoticeRules.shouldPrompt(latest: "1.3", current: "", lastPrompted: nil))
    }

    func test從舊版更新上來顯示這一版的文字() {
        let shown = UpdateNoticeRules.whatsNew(
            current: "1.2", lastOpened: "1.1", isExistingUser: true, notes: notes)
        XCTAssertEqual(shown, ["第一句", "第二句"])
    }

    func test同一版第二次打開不顯示() {
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.2", lastOpened: "1.2", isExistingUser: true, notes: notes))
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.2", lastOpened: "1.2.0", isExistingUser: true, notes: notes))
    }

    func test全新安裝不顯示() {
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.2", lastOpened: nil, isExistingUser: false, notes: notes))
    }

    func test沒有紀錄但已經有資料的舊使用者看得到() {
        let shown = UpdateNoticeRules.whatsNew(
            current: "1.2", lastOpened: nil, isExistingUser: true, notes: notes)
        XCTAssertEqual(shown, ["第一句", "第二句"])
    }

    func test這一版沒寫或是空的就不顯示() {
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.3", lastOpened: "1.2", isExistingUser: true, notes: notes))
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.4", lastOpened: "1.2", isExistingUser: true, notes: notes))
        XCTAssertNil(
            UpdateNoticeRules.whatsNew(current: "1.5", lastOpened: "1.2", isExistingUser: true, notes: notes))
    }

    func test版本號寫法不同也找得到同一版的文字() {
        XCTAssertEqual(UpdateNoticeRules.notes(for: "1.2.0", in: notes), ["第一句", "第二句"])
    }
}
