//! 生词本英文单词首个三十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起三十连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfg、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起；ababa 无三十连辅音；123 与空串无效。
        let result = WordbookEnglishFirstTrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起三十连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFG 大写同样第1位起；aeiou 无三十连辅音。
        let result = WordbookEnglishFirstTrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起三十连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起，并列取最前。
        let result = WordbookEnglishFirstTrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
