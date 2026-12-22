//! 生词本英文单词首个辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishFirstConsonantPositionDistribution(words: ["apple", "baker", "abacus", "aeibc", "aeioub", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 0, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "第 2 位")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndCountsYAsConsonant() {
        let result = WordbookEnglishFirstConsonantPositionDistribution(words: ["rhythm", "Apple", "A-E!I-O-U", "SKY"])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthOrLaterPositionAndNoConsonant() {
        let result = WordbookEnglishFirstConsonantPositionDistribution(words: ["aeioub", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 1, 1])
        XCTAssertEqual(result.peakLabel, "第 5 位+")
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstConsonantPositionDistribution(words: ["b", "aeiou", "aeioub"])
        XCTAssertEqual(result.peakLabel, "第 1 位")
        XCTAssertTrue(result.reconciles)
    }
}
