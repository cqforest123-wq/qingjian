//! 生词本英文标点构成分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishPunctuationDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketsAreMutuallyExclusiveInPriorityOrder() {
        let result = WordbookEnglishPunctuationDistribution(entries: [
            entry("don't"), entry("mother-in-law"), entry("rock 'n' roll"),
            entry("ice-cream cone"), entry("hello world"), entry("Qingjian"),
            entry("word2"), entry("café"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [2, 2, 1, 1, 2])
        XCTAssertEqual(result.total, 8)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesStayInPercentageDenominator() {
        let result = WordbookEnglishPunctuationDistribution(entries: [entry(""), entry("123!? 中文"), entry("cat")])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishPunctuationDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
