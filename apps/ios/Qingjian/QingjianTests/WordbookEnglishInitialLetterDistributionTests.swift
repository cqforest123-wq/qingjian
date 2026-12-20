//! 生词本英文单词首字母分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishInitialLetterDistributionTests: XCTestCase {
    func testCountsLettersCaseInsensitivelyAndKeepsAnomaliesSeparate() {
        let result = WordbookEnglishInitialLetterDistribution(words: ["apple", "Avocado", "banana", "123", "", "zoo"])

        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "a" })?.count, 2)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "b" })?.count, 1)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "z" })?.count, 1)
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 6.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyListReconciles() {
        let result = WordbookEnglishInitialLetterDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.count, 26)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testAllAnomaliesAreNotCountedAsLetters() {
        let result = WordbookEnglishInitialLetterDistribution(words: ["", "123", "中文", " élan"])

        XCTAssertEqual(result.total, 4)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertEqual(result.anomalyCount, 4)
        XCTAssertTrue(result.reconciles)
    }

    func testMixedCaseAndNonAsciiFirstCharacters() {
        let result = WordbookEnglishInitialLetterDistribution(words: ["A", "a", "Zebra", "zoo", "Éclair", "-word"])

        XCTAssertEqual(result.rows.first(where: { $0.letter == "a" })?.count, 2)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "z" })?.count, 2)
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "a" })?.percentage ?? .nan, 200.0 / 6.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
