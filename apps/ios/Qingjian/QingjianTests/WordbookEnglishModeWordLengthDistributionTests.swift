//! 生词本英文单词长度众数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishModeWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testModeExamplesAndBuckets() {
        let samples: [(english: String, bucket: Int)] = [
            ("hello", 3),
            ("a bb cc", 0),
            ("go home", 0),
            ("the cat sat", 1),
            ("good morning", 2),
            ("a bbbbbb cccccc", 4),
            ("don't", 0),
        ]

        for sample in samples {
            let result = WordbookEnglishModeWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testSeparatorsIgnoreCaseAndModeTiesChooseShortestLength() {
        let result = WordbookEnglishModeWordLengthDistribution(entries: [
            entry("Hello, WORLD!"), entry("go home"), entry("good morning"),
        ])

        // hello、world 长度 5 出现两次；2、4 与 4、7 并列时分别取 2 和 4。
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndEmptyDistribution() {
        let result = WordbookEnglishModeWordLengthDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("cat"),
        ])

        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 1)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)

        let empty = WordbookEnglishModeWordLengthDistribution(entries: [])
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.validCount, 0)
        XCTAssertEqual(empty.anomalyCount, 0)
        XCTAssertEqual(empty.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.anomalyPercentage, 0)
        XCTAssertTrue(empty.reconciles)
    }

    func testPercentagesUseValidAndTotalDenominators() {
        let result = WordbookEnglishModeWordLengthDistribution(entries: [
            entry("hello"), entry("a bb cc"), entry("good morning"), entry(""),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 1, 0])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 25, accuracy: 0.0001)
        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 3)
        XCTAssertTrue(result.reconciles)
    }
}
