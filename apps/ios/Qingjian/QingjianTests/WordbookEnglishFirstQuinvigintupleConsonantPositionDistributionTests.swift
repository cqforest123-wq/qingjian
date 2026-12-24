//! 生词本英文单词首个二十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfg 第1位起二十五连辅音；abcdfgbcdfgbcdfgbcdfgbcdfg、ebcdfgbcdfgbcdfgbcdfgbcdfg 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfg 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfg 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起；ababa 无二十五连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfg", "abcdfgbcdfgbcdfgbcdfgbcdfg", "ebcdfgbcdfgbcdfgbcdfgbcdfg", "aebcdfgbcdfgbcdfgbcdfgbcdfg", "aeabcdfgbcdfgbcdfgbcdfgbcdfg", "aeaabcdfgbcdfgbcdfgbcdfgbcdfg", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfg 第1位起二十五连辅音；BCDFGBCDFGBCDFGBCDFGBCDFG 大写同样第1位起；aeiou 无二十五连辅音。
        let result = WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起二十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfg 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuinvigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
