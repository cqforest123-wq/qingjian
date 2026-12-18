//! 生词本英文音节数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishSyllableDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsVowelGroupsForWordsAndPhrases() {
        let result = WordbookEnglishSyllableDistribution(entries: [
            entry("cat"), entry("hello"), entry("banana"), entry("education"), entry("queue"),
            entry("cat, hello"), entry("BLUE-sky"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [3, 1, 2, 1])
        XCTAssertEqual(result.validCount, 7)
        XCTAssertEqual(result.total, 7)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesUseTotalDenominatorAndBucketsUseValidDenominator() {
        let result = WordbookEnglishSyllableDistribution(entries: [
            entry(""), entry("123!? 中文"), entry("rhythm"), entry("cat"), entry("hello"),
        ])

        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishSyllableDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
