//! 生词本英文双写字母分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishDoubleLetterDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsAdjacentRepeatedLetterPairs() {
        let result = WordbookEnglishDoubleLetterDistribution(entries: [
            entry("aaa"), entry("book"), entry("mississippi"), entry("hello"), entry("cat"), entry("Aa"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 3, 1, 1])
        XCTAssertEqual(result.validCount, 6)
        XCTAssertTrue(result.reconciles)
    }

    func testNonLettersBreakAdjacencyAndPhrasesDoNotJoin() {
        let result = WordbookEnglishDoubleLetterDistribution(entries: [entry("a a"), entry("ab!ba"), entry("中aa")])

        XCTAssertEqual(result.rows.map(\.count), [2, 1, 0, 0])
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishDoubleLetterDistribution(entries: [
            entry(""), entry("中文"), entry("!?"), entry("cat"), entry("book"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishDoubleLetterDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
