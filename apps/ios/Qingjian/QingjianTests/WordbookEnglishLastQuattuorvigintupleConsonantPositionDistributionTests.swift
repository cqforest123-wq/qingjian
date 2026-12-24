//! 生词本英文单词末个二十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdf 倒数第24位起二十四连辅音；bcdfgbcdfgbcdfgbcdfgbcdfa、bcdfgbcdfgbcdfgbcdfgbcdfe 倒数第25位起；bcdfgbcdfgbcdfgbcdfgbcdfae 倒数第26位起；bcdfgbcdfgbcdfgbcdfgbcdfaea 倒数第27位起；bcdfgbcdfgbcdfgbcdfgbcdfaeaa 倒数第28位+起；ababa 无二十四连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdf", "bcdfgbcdfgbcdfgbcdfgbcdfa", "bcdfgbcdfgbcdfgbcdfgbcdfe", "bcdfgbcdfgbcdfgbcdfgbcdfae", "bcdfgbcdfgbcdfgbcdfgbcdfaea", "bcdfgbcdfgbcdfgbcdfgbcdfaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 25 位起二十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdf 倒数第24位起二十四连辅音；BCDFGBCDFGBCDFGBCDFGBCDF 大写同样倒数第24位起；aeiou 无二十四连辅音。
        let result = WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F", "BCDFGBCDFGBCDFGBCDFGBCDF", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfaeaa 倒数第28位+起二十四连辅音；bcdfgbcdfgbcdfgbcdfgbcdf 倒数第24位起，并列取最前。
        let result = WordbookEnglishLastQuattuorvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfaeaa", "bcdfgbcdfgbcdfgbcdfgbcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 24 位起二十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
