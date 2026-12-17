//! 生词本复习档位分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookStageDistributionTests: XCTestCase {
    private func entry(_ stage: Int = 0, mastered: Bool = false) -> QingjianEngine.WordbookEntry {
        var value = QingjianEngine.WordbookEntry(chinese: "词\(stage)", english: "word\(stage)",
                                                  ipa: "", pos: "n.", savedAt: Date())
        value.reviewStage = stage
        value.mastered = mastered
        return value
    }

    func testEmptyDistribution() {
        let result = WordbookStageDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSingleBucketHasFullShare() {
        let result = WordbookStageDistribution(entries: [entry()])
        XCTAssertEqual(result.rows[0].count, 1)
        XCTAssertEqual(result.rows[0].percentage, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleStagesAndMasteredReconcile() {
        let result = WordbookStageDistribution(entries: [
            entry(0), entry(1), entry(1), entry(3, mastered: true)
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 0, 0, 1])
        XCTAssertEqual(result.rows.map(\.percentage), [25, 50, 0, 0, 25])
        XCTAssertEqual(result.rows.reduce(0) { $0 + $1.percentage }, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testOutOfRangeStagesAreDisclosedSeparately() {
        let result = WordbookStageDistribution(entries: [entry(-1), entry(4), entry(2)])
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0])
        XCTAssertEqual(result.rows.reduce(result.anomalyPercentage) { $0 + $1.percentage },
                       100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testInvalidMasteredStageIsAlsoAnomalous() {
        let result = WordbookStageDistribution(entries: [entry(9, mastered: true)])
        XCTAssertEqual(result.anomalyCount, 1)
        XCTAssertEqual(result.rows.last?.count, 0)
        XCTAssertTrue(result.reconciles)
    }
}
