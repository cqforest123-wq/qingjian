//! 生词本收藏月份分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookCollectMonthDistributionTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0,
                      _ minute: Int = 0, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day,
                                           hour: hour, minute: minute, second: second))!
    }

    private func entry(_ savedAt: Date) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词", english: "word", ipa: "", pos: "n.",
                                     savedAt: savedAt)
    }

    func testMonthBoundaries() {
        let now = date(2026, 12, 31, 23, 59, 59)
        let result = WordbookCollectMonthDistribution(entries: [
            entry(date(2026, 12, 1)), entry(date(2026, 11, 30, 23, 59, 59)),
            entry(date(2026, 12, 31, 23, 59, 59))
        ], now: now, calendar: calendar)
        XCTAssertEqual(result.rows[0].count, 2)
        XCTAssertEqual(result.rows[1].count, 1)
    }

    func testYearBoundaryAndEarlierWindow() {
        let now = date(2027, 1, 15)
        let result = WordbookCollectMonthDistribution(entries: [
            entry(date(2026, 12, 12)), entry(date(2026, 8, 1)),
            entry(date(2026, 7, 31, 23, 59, 59))
        ], now: now, calendar: calendar)
        XCTAssertEqual(Array(result.rows.prefix(6).map(\.name)),
                       ["2027年1月", "2026年12月", "2026年11月", "2026年10月", "2026年9月", "2026年8月"])
        XCTAssertEqual(result.rows[1].count, 1)
        XCTAssertEqual(result.rows[5].count, 1)
        XCTAssertEqual(result.rows[6].count, 1)
    }

    func testFutureAndPreEpochDatesAreAnomalousButEpochIsEarlier() {
        let now = date(2026, 12, 20)
        let result = WordbookCollectMonthDistribution(entries: [
            entry(now.addingTimeInterval(1)), entry(date(2027, 1, 1)),
            entry(date(1969, 12, 31)), entry(Date(timeIntervalSince1970: 0))
        ], now: now, calendar: calendar)
        XCTAssertEqual(result.rows[6].count, 1)
        XCTAssertEqual(result.rows[7].count, 3)
    }

    func testEmptyAndNonemptyRowsReconcileWithPercentages() {
        let empty = WordbookCollectMonthDistribution(entries: [], now: date(2026, 12, 20),
                                                     calendar: calendar)
        XCTAssertTrue(empty.rows.isEmpty)
        XCTAssertEqual(empty.total, 0)
        XCTAssertTrue(empty.reconciles)

        let result = WordbookCollectMonthDistribution(entries: [
            entry(date(2026, 12, 1)), entry(date(2026, 12, 2)), entry(date(2026, 12, 3))
        ], now: date(2026, 12, 20), calendar: calendar)
        XCTAssertEqual(result.rows.count, 8)
        XCTAssertEqual(result.rows[0].count, 3)
        XCTAssertEqual(result.rows[0].percentage, 100, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 0)
        XCTAssertEqual(result.rows.reduce(0) { $0 + $1.count }, result.total)
        XCTAssertTrue(result.reconciles)

        let third = WordbookCollectMonthDistribution(entries: [
            entry(date(2026, 12, 1)), entry(date(2026, 11, 1)), entry(date(2026, 10, 1))
        ], now: date(2026, 12, 20), calendar: calendar)
        XCTAssertEqual(third.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
    }
}
