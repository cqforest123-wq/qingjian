//! 生词本英文单词首个二十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctovigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcd 第1位起二十八连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcd、ebcdfgbcdfgbcdfgbcdfgbcdfgbcd 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcd 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcd 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcd 第5位+起；ababa 无二十八连辅音；123 与空串无效。
        let result = WordbookEnglishFirstOctovigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcd", "abcdfgbcdfgbcdfgbcdfgbcdfgbcd", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcd", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcd", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcd", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcd", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctovigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcd 第1位起二十八连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCD 大写同样第1位起；aeiou 无二十八连辅音。
        let result = WordbookEnglishFirstOctovigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D", "BCDFGBCDFGBCDFGBCDFGBCDFGBCD", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcd 第5位+起二十八连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcd 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctovigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcd", "bcdfgbcdfgbcdfgbcdfgbcdfgbcd"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
