//! 生词本英文单词首个三十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptentrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起三十七连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起；ababa 无三十七连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起三十七连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFGB 大写同样第1位起；aeiou 无三十七连辅音。
        let result = WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起三十七连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptentrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
