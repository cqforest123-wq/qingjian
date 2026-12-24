//! 生词本英文单词首个二十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起二十六连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgb、ebcdfgbcdfgbcdfgbcdfgbcdfgb 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgb 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgb 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起；ababa 无二十六连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSexvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgb", "abcdfgbcdfgbcdfgbcdfgbcdfgb", "ebcdfgbcdfgbcdfgbcdfgbcdfgb", "aebcdfgbcdfgbcdfgbcdfgbcdfgb", "aeabcdfgbcdfgbcdfgbcdfgbcdfgb", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起二十六连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGB 大写同样第1位起；aeiou 无二十六连辅音。
        let result = WordbookEnglishFirstSexvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B", "BCDFGBCDFGBCDFGBCDFGBCDFGB", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgb 第5位+起二十六连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgb 第1位起，并列取最前。
        let result = WordbookEnglishFirstSexvigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgb", "bcdfgbcdfgbcdfgbcdfgbcdfgb"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
