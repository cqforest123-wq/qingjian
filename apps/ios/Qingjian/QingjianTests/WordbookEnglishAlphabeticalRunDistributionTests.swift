//! 生词本英文单词字母递增段峰值分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishAlphabeticalRunDistributionTests: XCTestCase {
    func testBucketsLongestStrictlyIncreasingRuns() {
        let result = WordbookEnglishAlphabeticalRunDistribution(words: ["abc", "abca", "zyx", "a", "a-bc", "abcdef"])

        XCTAssertEqual(result.rows.map(\.count), [2, 0, 3, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLongestRunWinsWhenRunsTie() {
        let result = WordbookEnglishAlphabeticalRunDistribution(words: ["abcxabc", "abxyc"])

        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 2])
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCaseAndNonLettersAcrossPhrases() {
        let result = WordbookEnglishAlphabeticalRunDistribution(words: ["A-b C", "ZYX", "123", "中文"])

        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishAlphabeticalRunDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testReconcilesBucketsAndInvalidSamplesIndependently() {
        let result = WordbookEnglishAlphabeticalRunDistribution(words: ["abc", "bc", "a", "!"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 0])
        XCTAssertEqual(result.invalidCount, 1)
        XCTAssertEqual(result.total, 4)
        XCTAssertTrue(result.reconciles)
    }
}
