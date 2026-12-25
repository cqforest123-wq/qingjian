//! 生词本英文单词首个三十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起三十五连辅音；abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg、ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第2位起；aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第3位起；aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第4位起；aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起；ababa 无三十五连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aeabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起三十五连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFG 大写同样第1位起；aeiou 无三十五连辅音。
        let result = WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第5位+起三十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuinquatrigintupleConsonantPositionDistribution(words: ["aeaabcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
