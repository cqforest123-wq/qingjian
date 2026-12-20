//! 生词本英文单词元音比例分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishVowelRatioDistributionTests: XCTestCase {
    func testBucketsWordsByVowelRatio() {
        let result = WordbookEnglishVowelRatioDistribution(words: ["rhythm", "strength", "apple", "banana", "audio", "aeiou"])

        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.rows.map(\.label), ["0%", "0%–25%", "25%–50%", "50%–75%", "75%–100%"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2])
        XCTAssertEqual(result.rows[4].percentage, 200.0 / 6.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.emptyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSeparatesAnomaliesAndEmptyWords() {
        let result = WordbookEnglishVowelRatioDistribution(words: ["123", "中文", "apple", ""])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.emptyCount, 1)
        XCTAssertEqual(result.rows[2].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasZeroPercentagesAndReconciles() {
        let result = WordbookEnglishVowelRatioDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == 0 })
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testRatioBoundariesEnterUpperBucket() {
        let result = WordbookEnglishVowelRatioDistribution(words: ["ab", "abcd"])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 1, 0])
        XCTAssertTrue(result.reconciles)
    }
}
