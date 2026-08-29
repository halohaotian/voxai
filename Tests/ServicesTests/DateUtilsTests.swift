import XCTest
@testable import VoxAI

/// 测试 DateUtils — relativeShort / timeShort / dayMonth。
final class DateUtilsTests: XCTestCase {

    // MARK: - relativeShort

    func testRelativeShortJustNow() {
        let now = Date()
        let result = DateUtils.relativeShort(now)
        XCTAssertEqual(result, "Just now", "current time should return 'Just now'")
    }

    func testRelativeShortMinutesAgo() {
        let date = Date().addingTimeInterval(-180) // 3 minutes ago
        let result = DateUtils.relativeShort(date)
        XCTAssertEqual(result, "3 min ago", "3 minutes ago should return '3 min ago'")
    }

    func testRelativeShortHoursAgo() {
        let date = Date().addingTimeInterval(-7200) // 2 hours ago
        let result = DateUtils.relativeShort(date)
        XCTAssertEqual(result, "2 h ago", "2 hours ago should return '2 h ago'")
    }

    func testRelativeShortYesterday() {
        let calendar = Calendar.current
        guard let yesterday = calendar.date(byAdding: .hour, value: -25, to: Date()) else {
            XCTFail("cannot construct yesterday date")
            return
        }
        let result = DateUtils.relativeShort(yesterday)
        // 25 hours ago might be "Yesterday HH:mm" or "1 d ago"
        XCTAssertTrue(result.contains("Yesterday") || result.contains("d ago"), "25 hours ago should contain 'Yesterday' or 'd ago'")
    }

    func testRelativeShortDaysAgo() {
        let date = Date().addingTimeInterval(-86400 * 3) // 3 days ago
        let result = DateUtils.relativeShort(date)
        XCTAssertEqual(result, "3 d ago", "3 days ago should return '3 d ago'")
    }

    func testRelativeShortOlderReturnsDate() {
        let date = Date().addingTimeInterval(-86400 * 10) // 10 days ago
        let result = DateUtils.relativeShort(date)
        XCTAssertTrue(result.contains("/"), "10 days ago should return MM/dd date format")
    }

    // MARK: - timeShort

    func testTimeShortFormat() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        guard let date = formatter.date(from: "2026-06-23 14:30:00") else {
            XCTFail("cannot construct test date")
            return
        }
        let result = DateUtils.timeShort(date)
        XCTAssertEqual(result, "14:30", "time format should be '14:30'")
    }

    func testTimeShortMidnight() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        guard let date = formatter.date(from: "2026-06-23 00:00:00") else {
            XCTFail("cannot construct test date")
            return
        }
        let result = DateUtils.timeShort(date)
        XCTAssertEqual(result, "00:00", "midnight should be '00:00'")
    }

    // MARK: - dayMonth

    func testDayMonthFormat() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: "2026-06-23") else {
            XCTFail("cannot construct test date")
            return
        }
        let result = DateUtils.dayMonth(date)
        XCTAssertEqual(result, "06/23", "date format should be '06/23'")
    }

    func testDayMonthSingleDigit() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: "2026-01-05") else {
            XCTFail("cannot construct test date")
            return
        }
        let result = DateUtils.dayMonth(date)
        XCTAssertEqual(result, "01/05", "single digit month/day should be '01/05'")
    }
}
