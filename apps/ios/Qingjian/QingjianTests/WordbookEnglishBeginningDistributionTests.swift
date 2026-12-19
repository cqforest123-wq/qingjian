//! 生词本英文词首构成分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishBeginningDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testGroupsWordsByFirstEnglishLetter() {
        let result = WordbookEnglishBeginningDistribution(entries: [
            entry("apple"), entry("egg"), entry("yellow"), entry("Yes"),
            entry("happy"), entry("Hat"), entry("cat"), entry("book"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [2, 2, 2, 2])
        XCTAssertEqual(result.rows.map(\.name), ["以元音开头", "以 y 开头", "以 h 开头", "以其他辅音开头"])
        XCTAssertEqual(result.validCount, 8)
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresLeadingNonLettersAndLetterCase() {
        let result = WordbookEnglishBeginningDistribution(entries: [
            entry("123 apple"), entry("!hello"), entry("  Yonder"), entry("?CAT"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishBeginningDistribution(entries: [
            entry(""), entry("中文"), entry("123"), entry("apple"), entry("cat"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishBeginningDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
