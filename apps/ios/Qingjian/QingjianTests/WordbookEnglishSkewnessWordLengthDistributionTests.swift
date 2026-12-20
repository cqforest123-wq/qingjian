//! 生词本英文单词长度偏度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishSkewnessWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testEmptyAndAnomalyEntries() {
        let empty = WordbookEnglishSkewnessWordLengthDistribution(entries: [])
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.validCount, 0)
        XCTAssertEqual(empty.anomalyCount, 0)
        XCTAssertEqual(empty.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.anomalyPercentage, 0)
        XCTAssertTrue(empty.reconciles)

        let anomaly = WordbookEnglishSkewnessWordLengthDistribution(entries: [entry(""), entry("123 !")])
        XCTAssertEqual(anomaly.total, 2)
        XCTAssertEqual(anomaly.validCount, 0)
        XCTAssertEqual(anomaly.anomalyCount, 2)
        XCTAssertEqual(anomaly.anomalyPercentage, 100, accuracy: 0.0001)
        XCTAssertTrue(anomaly.reconciles)
    }

    func testSingleWordAndEqualLengthsHaveZeroSkewness() {
        XCTAssertEqual(WordbookEnglishSkewnessWordLengthDistribution.skewness(in: "hello"), 0)
        XCTAssertEqual(WordbookEnglishSkewnessWordLengthDistribution.skewness(in: "aa bb cc"), 0)
        XCTAssertNil(WordbookEnglishSkewnessWordLengthDistribution.skewness(in: "中文 123"))
    }

    func testPositiveNegativeAndNearSymmetricSamples() {
        let positive = WordbookEnglishSkewnessWordLengthDistribution(entries: [entry("a a a abcde")])
        XCTAssertEqual(positive.rows[4].count, 1)

        let negative = WordbookEnglishSkewnessWordLengthDistribution(entries: [entry("a abcde abcde abcde")])
        XCTAssertEqual(negative.rows[0].count, 1)

        let symmetric = WordbookEnglishSkewnessWordLengthDistribution(entries: [entry("a bb cc ddd")])
        XCTAssertEqual(symmetric.rows[2].count, 1)
    }

    func testReconciliationAndPercentages() {
        let result = WordbookEnglishSkewnessWordLengthDistribution(entries: [
            entry("a a a abcde"), entry("a abcde abcde abcde"), entry("a bb cc ddd"), entry("!!!"),
        ])
        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 3)
        XCTAssertEqual(result.anomalyCount, 1)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
