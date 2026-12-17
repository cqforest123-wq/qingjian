//! 生词本周报纯逻辑测试。
import XCTest
@testable import Qingjian

final class ReviewWeeklyReportTests: XCTestCase {
    func testWeeklyTotalsAndUnavailableAccuracy() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = ISO8601DateFormatter().date(from: "2026-12-17T12:00:00Z")!
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        var footprint = QingjianEngine.LearningFootprint()
        footprint.daily[QingjianEngine.footprintDayKey(today)] =
            QingjianEngine.LearningFootprint.Day(lookups: 0, saves: 2, reviews: 3)
        footprint.daily[QingjianEngine.footprintDayKey(yesterday)] =
            QingjianEngine.LearningFootprint.Day(lookups: 0, saves: 1, reviews: 4)
        let entry = QingjianEngine.WordbookEntry(
            chinese: "你好", english: "hello", ipa: "", pos: "", savedAt: today,
            nextReviewAt: yesterday)

        let report = ReviewWeeklyReport.make(entries: [entry], footprint: footprint,
                                             now: now, calendar: calendar)

        XCTAssertEqual(report.days.count, 7)
        XCTAssertEqual(report.days.suffix(2).map(\.reviewCount), [4, 3])
        XCTAssertEqual(report.totalReviews, 7)
        XCTAssertEqual(report.newSaves, 3)
        XCTAssertEqual(report.dueUnreviewed, 1)
        XCTAssertNil(report.correctRate)
    }

    func testEmptyHistoryProducesSevenZeroDays() {
        let report = ReviewWeeklyReport.make(entries: [], footprint: .init(), now: Date())

        XCTAssertEqual(report.days.count, 7)
        XCTAssertTrue(report.days.allSatisfy { $0.reviewCount == 0 })
        XCTAssertEqual(report.totalReviews, 0)
        XCTAssertEqual(report.newSaves, 0)
        XCTAssertEqual(report.dueUnreviewed, 0)
        XCTAssertNil(report.correctRate)
    }
}
