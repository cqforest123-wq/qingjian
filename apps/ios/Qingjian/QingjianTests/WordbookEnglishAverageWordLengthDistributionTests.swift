//! 生词本英文平均单词长度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishAverageWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testSingleWordAndPhraseAverages() {
        let samples: [(english: String, bucket: Int)] = [
            ("cat", 0), ("go house", 1), ("aabcd abcde", 2), ("abcdef abcdef", 3), ("abcdefgh", 4),
        ]

        for sample in samples {
            let result = WordbookEnglishAverageWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExactBoundariesFallIntoLowerBucket() {
        let samples: [(english: String, bucket: Int)] = [
            ("cat", 0), ("four", 1), ("hello", 2), ("planet", 3),
        ]

        for sample in samples {
            let result = WordbookEnglishAverageWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testSeparatorsAndValidDenominator() {
        let result = WordbookEnglishAverageWordLengthDistribution(entries: [
            entry("cat-dog"), entry("abcd12efgh"), entry("three.seven"), entry("a b c"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 25, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishAverageWordLengthDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("cat"), entry("hello world"),
        ])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 50, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishAverageWordLengthDistribution(entries: [])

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
