//! 生词本英文单词长度中位数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishMedianWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testMedianExamplesAndHalfValueBuckets() {
        let samples: [(english: String, bucket: Int)] = [
            ("hello", 3),
            ("a bb", 0),
            ("go home", 1),
            ("the cat sat", 1),
            ("a bbbb", 1),
            ("good morning", 4),
        ]

        for sample in samples {
            let result = WordbookEnglishMedianWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testSeparatorsCaseAndDigits() {
        let result = WordbookEnglishMedianWordLengthDistribution(entries: [entry("Hello, WORLD! 123 a")])

        // 单词长度为 5、5、1，中位数为 5。
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndEmptyDistribution() {
        let result = WordbookEnglishMedianWordLengthDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("cat"),
        ])

        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 1)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)

        let empty = WordbookEnglishMedianWordLengthDistribution(entries: [])
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.validCount, 0)
        XCTAssertEqual(empty.anomalyCount, 0)
        XCTAssertEqual(empty.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.anomalyPercentage, 0)
        XCTAssertTrue(empty.reconciles)
    }

    func testPercentagesUseValidAndTotalDenominators() {
        let result = WordbookEnglishMedianWordLengthDistribution(entries: [
            entry("hello"), entry("a bb"), entry("good morning"), entry(""),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 1, 1])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[4].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 25, accuracy: 0.0001)
        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 3)
        XCTAssertTrue(result.reconciles)
    }
}
