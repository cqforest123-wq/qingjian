//! 生词本英文连续元音分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishVowelRunDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsLongestVowelRuns() {
        let result = WordbookEnglishVowelRunDistribution(entries: [
            entry("cat"), entry("queue"), entry("hello"), entry("rhythm"), entry("beautiful"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 0, 1, 1])
        XCTAssertEqual(result.validCount, 5)
        XCTAssertTrue(result.reconciles)
    }

    func testCaseInsensitiveAndNonLettersBreakRuns() {
        let result = WordbookEnglishVowelRunDistribution(entries: [entry("A-a! e2I oU")])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testPhraseDoesNotJoinVowelRunsAcrossWords() {
        let result = WordbookEnglishVowelRunDistribution(entries: [entry("a e")])

        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishVowelRunDistribution(entries: [
            entry(""), entry("中文"), entry("!?"), entry("cat"), entry("aeiou"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[4].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishVowelRunDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
