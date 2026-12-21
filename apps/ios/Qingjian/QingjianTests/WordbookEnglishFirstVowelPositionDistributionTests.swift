//! 生词本英文单词首个元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishFirstVowelPositionDistribution(words: ["apple", "egg", "cat", "book", "string", "strength", "sky", "rhythm", "queue", "123", ""])

        XCTAssertEqual(result.rows.map(\.count), [2, 3, 0, 2, 0, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 11)
        XCTAssertEqual(result.peakLabel, "第 2 位")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstVowelPositionDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersFromPhrasesAndIgnoresCase() {
        let result = WordbookEnglishFirstVowelPositionDistribution(words: ["well-known", "Apple", "SKY"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthOrLaterPositionUsesOverflowBucket() {
        let result = WordbookEnglishFirstVowelPositionDistribution(words: ["rhythms-and"])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 5 位+")
        XCTAssertTrue(result.reconciles)
    }
}
