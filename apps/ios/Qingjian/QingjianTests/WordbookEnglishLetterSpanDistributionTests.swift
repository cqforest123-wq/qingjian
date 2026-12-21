//! 生词本英文单词字母跨度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLetterSpanDistributionTests: XCTestCase {
    func testBucketsWordsByAlphabeticalSpan() {
        let result = WordbookEnglishLetterSpanDistribution(
            words: ["aaa", "banana", "apple", "zebra", "cat", "dog"]
        )

        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.rows.map(\.label), ["跨度 0", "跨度 1-5", "跨度 6-10", "跨度 11-15", "跨度 16-20", "跨度 21-25"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 3, 1, 1])
        XCTAssertEqual(result.rows[3].percentage, 50.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testLettersAreCaseInsensitiveAndOnlyAsciiLettersCount() {
        let result = WordbookEnglishLetterSpanDistribution(words: ["AaA", "aZ", "bA"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testSeparatesAnomaliesAndEmptyWords() {
        let result = WordbookEnglishLetterSpanDistribution(words: ["123", "中文", "banana", ""])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.emptyCount, 1)
        XCTAssertEqual(result.rows[3].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasZeroPercentagesAndReconciles() {
        let result = WordbookEnglishLetterSpanDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == 0 })
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
