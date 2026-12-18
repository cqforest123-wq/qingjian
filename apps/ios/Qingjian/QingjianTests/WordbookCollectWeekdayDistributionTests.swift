//! 生词本收藏星期分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookCollectWeekdayDistributionTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func entry(_ savedAt: Date) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词", english: "word", ipa: "", pos: "n.",
                                     savedAt: savedAt)
    }

    func testCalendarWeekdaysMapToMondayFirstBuckets() {
        let dates = (1...7).map { date(2026, 6, $0) }
        let result = WordbookCollectWeekdayDistribution(entries: dates.map(entry),
                                                        now: date(2026, 6, 30),
                                                        calendar: calendar)
        XCTAssertEqual(result.rows.map(\.name), ["周一", "周二", "周三", "周四", "周五", "周六", "周日"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 1, 1, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMissingAndInvalidDatesAreReportedAsUnknown() {
        let result = WordbookCollectWeekdayDistribution(entries: [
            entry(Date(timeIntervalSince1970: 0)),
            entry(date(1969, 12, 31)),
            entry(date(2026, 6, 2).addingTimeInterval(1)),
            entry(Date(timeIntervalSince1970: .nan))
        ], now: date(2026, 6, 2), calendar: calendar)
        XCTAssertEqual(result.unknownCount, 4)
        XCTAssertEqual(result.unknownPercentage, 100, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), Array(repeating: 0, count: 7))
        XCTAssertTrue(result.reconciles)
    }

    func testBucketsAndUnknownReconcileWithTotal() {
        let result = WordbookCollectWeekdayDistribution(entries: [
            entry(date(2026, 6, 1)), entry(date(2026, 6, 2)),
            entry(date(1969, 12, 31))
        ], now: date(2026, 6, 30), calendar: calendar)
        XCTAssertEqual(result.rows[0].count, 1)
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].count, 1)
        XCTAssertEqual(result.unknownCount, 1)
        XCTAssertEqual(result.unknownPercentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.reduce(result.unknownCount) { $0 + $1.count }, result.total)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasZeroCountsAndPercentages() {
        let result = WordbookCollectWeekdayDistribution(entries: [], calendar: calendar)
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), Array(repeating: 0, count: 7))
        XCTAssertEqual(result.rows.map(\.percentage), Array(repeating: 0, count: 7))
        XCTAssertEqual(result.unknownCount, 0)
        XCTAssertEqual(result.unknownPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
