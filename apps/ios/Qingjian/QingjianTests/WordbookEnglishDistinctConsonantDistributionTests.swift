//! 生词本英文单词中不同辅音种类数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishDistinctConsonantDistributionTests: XCTestCase {
    func testBucketsWordsByDistinctConsonantKinds() {
        let result = WordbookEnglishDistinctConsonantDistribution(
            words: ["rhythm", "banana", "aeiou", "strength", "queue"]
        )

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.rows.map(\.label), ["0 种", "1 种", "2 种", "3 种", "4 种", "5 种", "6 种及以上"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 0, 0, 1, 1])
        XCTAssertEqual(result.rows[6].percentage, 20, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testConsonantsAreCaseInsensitiveAndDuplicatesCountOnce() {
        let result = WordbookEnglishDistinctConsonantDistribution(words: ["BbB", "RhYThM", "AEIOU"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.rows[1].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testSeparatesAnomaliesAndEmptyWords() {
        let result = WordbookEnglishDistinctConsonantDistribution(words: ["123", "中文", "banana", ""])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.emptyCount, 1)
        XCTAssertEqual(result.rows[2].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasZeroPercentagesAndReconciles() {
        let result = WordbookEnglishDistinctConsonantDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == 0 })
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertEqual(result.emptyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
