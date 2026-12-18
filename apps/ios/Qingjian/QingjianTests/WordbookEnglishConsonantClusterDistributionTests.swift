//! 生词本英文连续辅音分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishConsonantClusterDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsLongestConsonantClusters() {
        let result = WordbookEnglishConsonantClusterDistribution(entries: [
            entry("cat"), entry("hello"), entry("strength"), entry("queue"), entry("aeiou"), entry("rhythm"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 0, 2])
        XCTAssertEqual(result.validCount, 6)
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCaseAndBreaksClustersOnNonLetters() {
        let result = WordbookEnglishConsonantClusterDistribution(entries: [entry("StReNgTh! ice cream-2")])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testPhraseUsesLongestClusterAcrossWords() {
        let result = WordbookEnglishConsonantClusterDistribution(entries: [entry("ice cream")])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0])
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishConsonantClusterDistribution(entries: [
            entry(""), entry("中文"), entry("!?"), entry("cat"), entry("aeiou"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishConsonantClusterDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
