//! 生词本英文首字母分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookInitialLetterDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketBoundaries() {
        let result = WordbookInitialLetterDistribution(entries: [
            entry("A"), entry("D"), entry("E"), entry("H"), entry("I"), entry("L"),
            entry("M"), entry("P"), entry("Q"), entry("T"), entry("U"), entry("Z")
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 2, 2, 2, 2, 2])
        XCTAssertEqual(result.rows.map(\.name), ["A–D", "E–H", "I–L", "M–P", "Q–T", "U–Z"])
        XCTAssertTrue(result.reconciles)
    }

    func testCaseAndLeadingWhitespaceAndPunctuationAreIgnored() {
        let result = WordbookInitialLetterDistribution(entries: [
            entry("apple"), entry("   bumble"), entry("...- cove"), entry("—zebra")
        ])
        XCTAssertEqual(result.rows.map(\.count), [3, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEntriesWithoutEnglishLettersAreAnomalies() {
        let result = WordbookInitialLetterDistribution(entries: [entry(""), entry("123"), entry("—!? ")])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testPercentagesUseAllEntriesIncludingAnomalies() {
        let result = WordbookInitialLetterDistribution(entries: [entry("A"), entry("e"), entry("?")])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.reduce(result.anomalyPercentage) { $0 + $1.percentage }, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasZeroPercentages() {
        let result = WordbookInitialLetterDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
