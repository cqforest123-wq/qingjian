//! 生词本英文元音占比分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishVowelDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketsAreCaseInsensitiveAndCountOnlyEnglishLetters() {
        let result = WordbookEnglishVowelDistribution(entries: [
            entry("rhythm!"), entry("strand"), entry("cat"),
            entry("plane"), entry("aeiouBCDFG"), entry("AEIOU"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 2, 1, 1])
        XCTAssertEqual(result.total, 6)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesRemainInPercentageDenominator() {
        let result = WordbookEnglishVowelDistribution(entries: [entry(""), entry("123!? 中文"), entry("cat")])

        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishVowelDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
