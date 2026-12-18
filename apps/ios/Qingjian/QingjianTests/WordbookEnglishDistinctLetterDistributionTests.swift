//! 生词本英文不同字母数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishDistinctLetterDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsDistinctLettersIntoBuckets() {
        let result = WordbookEnglishDistinctLetterDistribution(entries: [
            entry("a"), entry("Aa"), entry("cat"), entry("banana"), entry("hello"), entry("mississippi"),
            entry("apple"), entry("orange"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [2, 2, 3, 0, 1])
        XCTAssertEqual(result.validCount, 8)
        XCTAssertTrue(result.reconciles)
    }

    func testCountsPhraseAcrossWholeEnglishField() {
        let result = WordbookEnglishDistinctLetterDistribution(entries: [entry("ice cream")])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCaseAndNonLetters() {
        let result = WordbookEnglishDistinctLetterDistribution(entries: [entry("A-a! B2b C")])

        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0])
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishDistinctLetterDistribution(entries: [
            entry(""), entry("中文"), entry("!?"), entry("cat"), entry("aeiou"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishDistinctLetterDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
