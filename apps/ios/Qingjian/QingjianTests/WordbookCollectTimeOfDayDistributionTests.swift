//! 生词本收藏时段分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookCollectTimeOfDayDistributionTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    private func date(hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 2, hour: hour))!
    }

    private func entry(_ savedAt: Date) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词", english: "word", ipa: "", pos: "n.",
                                     savedAt: savedAt)
    }

    func testHourBoundariesMapToFourPeriods() {
        let hours = [0, 5, 6, 11, 12, 17, 18, 23]
        let result = WordbookCollectTimeOfDayDistribution(
            entries: hours.map { entry(date(hour: $0)) }, now: date(hour: 23).addingTimeInterval(1),
            calendar: calendar)
        XCTAssertEqual(result.rows.map(\.name), ["凌晨", "上午", "下午", "晚上"])
        XCTAssertEqual(result.rows.map(\.count), [2, 2, 2, 2])
        XCTAssertTrue(result.reconciles)
    }

    func testEpochFutureAndNonFiniteDatesAreUnknown() {
        let now = date(hour: 12)
        let result = WordbookCollectTimeOfDayDistribution(entries: [
            entry(Date(timeIntervalSince1970: 0)),
            entry(date(hour: 12).addingTimeInterval(1)),
            entry(Date(timeIntervalSince1970: .nan)),
            entry(date(hour: 6))
        ], now: now, calendar: calendar)
        XCTAssertEqual(result.unknownCount, 3)
        XCTAssertEqual(result.unknownPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testPercentagesUseAllEntriesIncludingUnknown() {
        let result = WordbookCollectTimeOfDayDistribution(entries: [
            entry(date(hour: 1)), entry(date(hour: 7)), entry(Date(timeIntervalSince1970: 0))
        ], now: date(hour: 23).addingTimeInterval(1), calendar: calendar)
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.unknownPercentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.reduce(result.unknownCount) { $0 + $1.count }, result.total)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasZeroCountsAndPercentages() {
        let result = WordbookCollectTimeOfDayDistribution(entries: [], calendar: calendar)
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.unknownCount, 0)
        XCTAssertEqual(result.unknownPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
