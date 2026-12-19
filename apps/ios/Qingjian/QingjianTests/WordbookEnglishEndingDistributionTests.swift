//! 生词本英文词尾构成分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishEndingDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testGroupsCommonWordEndings() {
        let result = WordbookEnglishEndingDistribution(entries: [
            entry("make"), entry("apple"), entry("banana"), entry("ski"),
            entry("happy"), entry("sky"), entry("cat"), entry("book"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [2, 2, 2, 2])
        XCTAssertEqual(result.rows.map(\.name), ["以 e 结尾", "以其他元音结尾", "以 y 结尾", "以其他辅音结尾"])
        XCTAssertEqual(result.validCount, 8)
        XCTAssertTrue(result.reconciles)
    }

    func testUsesLastEnglishLetterAndIgnoresTrailingCharacters() {
        let result = WordbookEnglishEndingDistribution(entries: [
            entry("ice cream"), entry("Hello!"), entry("MAKE"), entry("banana 123...") ,
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishEndingDistribution(entries: [
            entry(""), entry("中文"), entry("123"), entry("cat"), entry("apple"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishEndingDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
