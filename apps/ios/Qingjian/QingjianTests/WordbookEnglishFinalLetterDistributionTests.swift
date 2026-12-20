//! 生词本英文单词尾字母分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFinalLetterDistributionTests: XCTestCase {
    func testCountsFinalLettersCaseInsensitively() {
        let result = WordbookEnglishFinalLetterDistribution(words: ["apple", "AvocadO", "bananA", "pasta", "Z", "cab"])

        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "a" })?.count, 2)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "e" })?.count, 1)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "o" })?.count, 1)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "b" })?.count, 1)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.emptyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testKeepsNonLetterFinalCharactersSeparate() {
        let result = WordbookEnglishFinalLetterDistribution(words: ["cat7", "dog!", "bird中", "apple", ""])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.rows.first(where: { $0.letter == "e" })?.count, 1)
        XCTAssertTrue(result.rows.filter { ["t", "g", "d"].contains($0.letter) }.allSatisfy { $0.count == 0 })
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.emptyCount, 1)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 20, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookReconciles() {
        let result = WordbookEnglishFinalLetterDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.count, 26)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.emptyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testAllNonemptyAnomaliesStayOutOfLetterBuckets() {
        let result = WordbookEnglishFinalLetterDistribution(words: ["123", "word-", "中文"])

        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.emptyCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
