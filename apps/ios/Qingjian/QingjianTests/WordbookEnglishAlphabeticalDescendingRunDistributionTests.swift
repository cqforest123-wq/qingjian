//! 生词本英文单词字母递减段峰值分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishAlphabeticalDescendingRunDistributionTests: XCTestCase {
    func testBucketsLongestStrictlyDescendingRuns() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: ["zyx", "zyxa", "abc", "a", "z-yx", "fedcba"])

        XCTAssertEqual(result.rows.map(\.count), [2, 0, 2, 2])
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCaseAndBreaksWhenLettersStopDescending() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: ["Z-a B"])

        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0])
        XCTAssertEqual(result.peakLabel, "峰值 2")
        XCTAssertTrue(result.reconciles)
    }

    func testNonLettersDoNotBreakDescendingRuns() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: ["z-yx"])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testWordsWithoutEnglishLettersAreInvalid() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: ["123", "中文"])

        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testTiedPeakUsesSmallerBucket() {
        let result = WordbookEnglishAlphabeticalDescendingRunDistribution(words: ["abc", "zy", "!"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0])
        XCTAssertEqual(result.peakLabel, "峰值 1")
        XCTAssertTrue(result.reconciles)
    }
}
