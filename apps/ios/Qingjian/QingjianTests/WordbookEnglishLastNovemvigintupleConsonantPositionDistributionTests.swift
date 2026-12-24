//! 生词本英文单词末个二十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第29位起二十九连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfa、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfe 倒数第30位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfae 倒数第31位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaea 倒数第32位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaeaa 倒数第33位+起；ababa 无二十九连辅音；123 与空串无效。
        let result = WordbookEnglishLastNovemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfe", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 30 位起二十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第29位起二十九连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDF 大写同样倒数第29位起；aeiou 无二十九连辅音。
        let result = WordbookEnglishLastNovemvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDF", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaeaa 倒数第33位+起二十九连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第29位起，并列取最前。
        let result = WordbookEnglishLastNovemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 29 位起二十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
