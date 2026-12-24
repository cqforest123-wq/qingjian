//! 生词本英文单词末个二十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第26位起二十六连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgba、bcdfgbcdfgbcdfgbcdfgbcdfgbe 倒数第27位起；bcdfgbcdfgbcdfgbcdfgbcdfgbae 倒数第28位起；bcdfgbcdfgbcdfgbcdfgbcdfgbaea 倒数第29位起；bcdfgbcdfgbcdfgbcdfgbcdfgbaeaa 倒数第30位+起；ababa 无二十六连辅音；123 与空串无效。
        let result = WordbookEnglishLastSexvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgb", "bcdfgbcdfgbcdfgbcdfgbcdfgba", "bcdfgbcdfgbcdfgbcdfgbcdfgbe", "bcdfgbcdfgbcdfgbcdfgbcdfgbae", "bcdfgbcdfgbcdfgbcdfgbcdfgbaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 27 位起二十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第26位起二十六连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGB 大写同样倒数第26位起；aeiou 无二十六连辅音。
        let result = WordbookEnglishLastSexvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B", "BCDFGBCDFGBCDFGBCDFGBCDFGB", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbaeaa 倒数第30位+起二十六连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第26位起，并列取最前。
        let result = WordbookEnglishLastSexvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgb"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 26 位起二十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
