//! 生词本英文词长分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketBoundaries() {
        let result = WordbookWordLengthDistribution(entries: [
            entry("abc"), entry("abcd"), entry("abcde"), entry("abcdef"),
            entry("abcdefg"), entry("abcdefgh"), entry("abcdefghij"), entry("abcdefghijk")
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 2, 2, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyEnglishLettersContributeToLength() {
        let result = WordbookWordLengthDistribution(entries: [entry("ab-c"), entry("ab cd"), entry("a'b")])
        XCTAssertEqual(result.rows[0].count, 2)
        XCTAssertEqual(result.rows[1].count, 1)
        XCTAssertEqual(result.anomalyCount, 0)
    }

    func testEmptyAndNumericEnglishAreAnomalies() {
        let result = WordbookWordLengthDistribution(entries: [entry(""), entry("123"), entry("42-a")])
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.rows[0].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testPercentagesUseAllEntriesIncludingAnomalies() {
        let result = WordbookWordLengthDistribution(entries: [entry("a"), entry("abcd"), entry("-")])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.reduce(result.anomalyPercentage) { $0 + $1.percentage }, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasZeroPercentages() {
        let result = WordbookWordLengthDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testMixedCaseLettersAreCounted() {
        let result = WordbookWordLengthDistribution(entries: [entry("AbC-dEf")])
        XCTAssertEqual(result.rows[2].count, 1)
        XCTAssertTrue(result.reconciles)
    }
}
