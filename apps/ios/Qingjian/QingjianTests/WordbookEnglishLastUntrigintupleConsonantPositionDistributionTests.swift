//! 生词本英文单词末个三十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUntrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第31位起三十一连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgba、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbe 倒数第32位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbae 倒数第33位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaea 倒数第34位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaeaa 倒数第35位+起；ababa 无三十一连辅音；123 与空串无效。
        let result = WordbookEnglishLastUntrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgba", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbe", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 32 位起三十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUntrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第31位起三十一连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGB 大写同样倒数第31位起；aeiou 无三十一连辅音。
        let result = WordbookEnglishLastUntrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGB", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaeaa 倒数第35位+起三十一连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb 倒数第31位起，并列取最前。
        let result = WordbookEnglishLastUntrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 31 位起三十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
