//! 生词本英文单词首个三十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起三十四连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第5位+起；ababa 无三十四连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起三十四连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDF 大写同样第1位起；aeiou 无三十四连辅音。
        let result = WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDF", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第5位+起三十四连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuattuortrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
