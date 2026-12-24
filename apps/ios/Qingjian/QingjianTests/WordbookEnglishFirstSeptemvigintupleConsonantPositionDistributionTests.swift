//! 生词本英文单词首个二十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptemvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起二十七连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbc、ebcdfgbcdfgbcdfgbcdfgbcdfgbc 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbc 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbc 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbc 第5位+起；ababa 无二十七连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbc", "abcdfgbcdfgbcdfgbcdfgbcdfgbc", "ebcdfgbcdfgbcdfgbcdfgbcdfgbc", "aebcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbc", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起二十七连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBC 大写同样第1位起；aeiou 无二十七连辅音。
        let result = WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbc 第5位+起二十七连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptemvigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
