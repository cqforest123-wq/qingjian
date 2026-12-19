//! 生词本英文首尾字母关系分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstLastDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testGroupsByFirstAndLastEnglishLetter() {
        let result = WordbookEnglishFirstLastDistribution(entries: [
            entry("level"), entry("noon"), entry("Anna"),
            entry("cat"), entry("ice cream"), entry("Hello!"),
            entry("a"), entry("x9"),
        ])

        XCTAssertEqual(result.rows.map(\.name), ["首尾同字母", "首尾不同字母", "单个英文字母"])
        XCTAssertEqual(result.rows.map(\.count), [3, 3, 2])
        XCTAssertEqual(result.validCount, 8)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishFirstLastDistribution(entries: [
            entry(""), entry("123"), entry("中文"),
            entry("level"), entry("cat"), entry("a"),
        ])

        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.validCount, 3)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1])
        for percentage in result.rows.map(\.percentage) {
            XCTAssertEqual(percentage, 100.0 / 3, accuracy: 0.0001)
        }
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishFirstLastDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
