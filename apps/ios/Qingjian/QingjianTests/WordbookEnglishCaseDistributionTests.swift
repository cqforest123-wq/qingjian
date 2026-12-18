//! 生词本英文大小写构成分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishCaseDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketsByEnglishLetterCase() {
        let result = WordbookEnglishCaseDistribution(entries: [
            entry("hello"), entry("Hello"), entry("HELLO"), entry("hELLo"), entry("H-ello"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1])
        XCTAssertEqual(result.validCount, 5)
        XCTAssertEqual(result.rows[1].percentage, 40, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testNonLettersDoNotAffectCaseBucketsAndInvalidEntriesAreExcludedFromDenominator() {
        let result = WordbookEnglishCaseDistribution(entries: [
            entry("Hello-2"), entry("!!!"), entry("中文"), entry(""),
        ])

        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0])
        XCTAssertEqual(result.rows[1].percentage, 100, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 75, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionDoesNotDivideByZero() {
        let result = WordbookEnglishCaseDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
