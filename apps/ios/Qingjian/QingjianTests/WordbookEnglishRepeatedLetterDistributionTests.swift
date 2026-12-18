//! 生词本英文重复字母分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishRepeatedLetterDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsDistinctRepeatedLettersAcrossWordsAndPhrases() {
        let result = WordbookEnglishRepeatedLetterDistribution(entries: [
            entry("cat"), entry("hello"), entry("banana"), entry("mississippi"), entry("Aa"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1])
        XCTAssertEqual(result.validCount, 5)
        XCTAssertEqual(result.total, 5)
        XCTAssertTrue(result.reconciles)
    }

    func testCountsRepeatedLettersAcrossWholePhrase() {
        let result = WordbookEnglishRepeatedLetterDistribution(entries: [entry("ab cd a")])

        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishRepeatedLetterDistribution(entries: [
            entry(""), entry("中文"), entry("!?"), entry("cat"), entry("hello"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishRepeatedLetterDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
