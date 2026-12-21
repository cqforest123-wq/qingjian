//! 生词本英文单词中不同元音种类数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishDistinctVowelDistributionTests: XCTestCase {
    func testBucketsWordsByDistinctVowelKinds() {
        let words = ["rhythm", "apple", "banana", "audio", "aeiou", "education", "queue"]
        let result = WordbookEnglishDistinctVowelDistribution(words: words)

        XCTAssertEqual(result.total, 7)
        XCTAssertEqual(result.rows.map(\.label), ["0 种", "1 种", "2 种", "3 种", "4 种", "5 种"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 2, 0, 1, 2])
        XCTAssertEqual(result.rows[2].percentage, 200.0 / 7.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testVowelsAreCaseInsensitiveAndDuplicatesCountOnce() {
        let result = WordbookEnglishDistinctVowelDistribution(words: ["AaA", "Eee", "AEIOU", "rhythm"])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 0, 0, 0, 1])
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testSeparatesAnomaliesAndEmptyWords() {
        let result = WordbookEnglishDistinctVowelDistribution(words: ["123", "中文", "apple", ""])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.emptyCount, 1)
        XCTAssertEqual(result.rows[2].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasZeroPercentagesAndReconciles() {
        let result = WordbookEnglishDistinctVowelDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == 0 })
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
