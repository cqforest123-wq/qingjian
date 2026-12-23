//! 生词本英文单词首个二十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTrevigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcd 第1位起二十三连辅音；abcdfgbcdfgbcdfgbcdfgbcd、ebcdfgbcdfgbcdfgbcdfgbcd 第2位起；aebcdfgbcdfgbcdfgbcdfgbcd 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcd 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcd 第5位+起；ababa 无二十三连辅音；123 与空串无效。
        let result = WordbookEnglishFirstTrevigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcd", "abcdfgbcdfgbcdfgbcdfgbcd", "ebcdfgbcdfgbcdfgbcdfgbcd", "aebcdfgbcdfgbcdfgbcdfgbcd", "aeabcdfgbcdfgbcdfgbcdfgbcd", "aeaabcdfgbcdfgbcdfgbcdfgbcd", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTrevigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcd 第1位起二十三连辅音；BCDFGBCDFGBCDFGBCDFGBCD 大写同样第1位起；aeiou 无二十三连辅音。
        let result = WordbookEnglishFirstTrevigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D", "BCDFGBCDFGBCDFGBCDFGBCD", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcd 第5位+起二十三连辅音；bcdfgbcdfgbcdfgbcdfgbcd 第1位起，并列取最前。
        let result = WordbookEnglishFirstTrevigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcd", "bcdfgbcdfgbcdfgbcdfgbcd"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
