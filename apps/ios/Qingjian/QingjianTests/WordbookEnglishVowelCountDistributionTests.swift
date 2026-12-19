//! 生词本英文元音个数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishVowelCountDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsVowelsIntoFiveBuckets() {
        let result = WordbookEnglishVowelCountDistribution(entries: [
            entry("sky"), entry("rhythm"), entry("cat"), entry("apple"), entry("banana"), entry("education"),
        ])

        XCTAssertEqual(result.rows.map(\.name), ["无元音", "1 个元音", "2 个元音", "3 个元音", "4 个及以上元音"])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 1])
        XCTAssertEqual(result.validCount, 6)
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCasePunctuationAndDigits() {
        let result = WordbookEnglishVowelCountDistribution(entries: [entry("A!e-IOU 123"), entry("Y"), entry("RhYthm")])

        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 200.0 / 3, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishVowelCountDistribution(entries: [entry(""), entry("123"), entry("中文"), entry("cat")])

        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 1)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0])
        for (index, percentage) in [0.0, 100.0, 0.0, 0.0, 0.0].enumerated() {
            XCTAssertEqual(result.rows[index].percentage, percentage, accuracy: 0.0001)
        }
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishVowelCountDistribution(entries: [])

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
