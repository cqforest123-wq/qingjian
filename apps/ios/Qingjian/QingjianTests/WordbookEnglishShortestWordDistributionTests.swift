//! 生词本英文最短单词长度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishShortestWordDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testShortestWordBucketBoundaries() {
        let samples: [(english: String, bucket: Int)] = [
            ("a cat", 0), ("I am", 0), ("go home", 1), ("the cat", 2),
            ("good morning", 3), ("hello", 4), ("hello world", 4),
            ("don't", 0), ("well-known", 3),
        ]

        for sample in samples {
            let result = WordbookEnglishShortestWordDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testNonLettersSeparateWordsAndBucketsUseValidDenominator() {
        let result = WordbookEnglishShortestWordDistribution(entries: [
            entry("AB-CD"), entry("ab12cdef"), entry("one.two"), entry("a b c"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 25, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishShortestWordDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("a cat"), entry("hello world"),
        ])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[4].percentage, 50, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishShortestWordDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        for row in result.rows {
            XCTAssertEqual(row.percentage, 0, accuracy: 0.0001)
        }
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
