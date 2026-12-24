//! 生词本英文单词首个三十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUntrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起三十一连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起；ababa 无三十一连辅音；123 与空串无效。
        let result = WordbookEnglishFirstUntrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUntrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起三十一连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGB 大写同样第1位起；aeiou 无三十一连辅音。
        let result = WordbookEnglishFirstUntrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGB", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起三十一连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起，并列取最前。
        let result = WordbookEnglishFirstUntrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
