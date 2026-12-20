//! 生词本英文单词长度标准差分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishStdDevWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testSingleWordAndEqualLengthWordsHaveZeroDeviation() {
        let single = WordbookEnglishStdDevWordLengthDistribution(entries: [entry("hello")])
        XCTAssertEqual(single.rows.map(\.count), [1, 0, 0, 0, 0])
        XCTAssertEqual(single.rows[0].percentage, 100)
        XCTAssertTrue(single.reconciles)

        let equal = WordbookEnglishStdDevWordLengthDistribution(entries: [entry("cat dog")])
        XCTAssertEqual(equal.rows.map(\.count), [1, 0, 0, 0, 0])
        XCTAssertTrue(equal.reconciles)
    }

    func testHandCalculatedPopulationStandardDeviationBuckets() {
        let samples: [(english: String, bucket: Int)] = [
            ("a bb", 0), // 长度 1、2：均值 1.5，总体标准差 0.5。
            ("a bbb", 1), // 长度 1、3：总体标准差 1。
            ("a bbbb", 2), // 长度 1、4：总体标准差 1.5。
            ("a bbbbb", 3), // 长度 1、5：总体标准差 2。
            ("a bbbbbb", 4), // 长度 1、6：总体标准差 2.5。
        ]

        for sample in samples {
            let result = WordbookEnglishStdDevWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testAnomaliesPercentagesAndEmptyDistribution() {
        let result = WordbookEnglishStdDevWordLengthDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("hello"), entry("a bbb"),
        ])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)

        let empty = WordbookEnglishStdDevWordLengthDistribution(entries: [])
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.validCount, 0)
        XCTAssertEqual(empty.anomalyCount, 0)
        XCTAssertEqual(empty.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.anomalyPercentage, 0)
        XCTAssertTrue(empty.reconciles)
    }
}
