//! 生词本英文单词首个二十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起二十九连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdf、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第5位+起；ababa 无二十九连辅音；123 与空串无效。
        let result = WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起二十九连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDF 大写同样第1位起；aeiou 无二十九连辅音。
        let result = WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDF", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第5位+起二十九连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起，并列取最前。
        let result = WordbookEnglishFirstNovemvigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
