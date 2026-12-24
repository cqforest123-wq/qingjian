//! 生词本英文单词首个三十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuotrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起三十二连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第5位+起；ababa 无三十二连辅音；123 与空串无效。
        let result = WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起三十二连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC 大写同样第1位起；aeiou 无三十二连辅音。
        let result = WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第5位+起三十二连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuotrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
