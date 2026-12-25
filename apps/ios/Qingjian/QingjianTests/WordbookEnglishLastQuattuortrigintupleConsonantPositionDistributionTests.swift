//! 生词本英文单词末个三十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuortrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第34位起三十四连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffca、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffce 倒数第35位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcae 倒数第36位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaea 倒数第37位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaeaa 倒数第38位+起；ababa 无三十四连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffca", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffce", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 35 位起三十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第34位起三十四连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDF 大写同样倒数第34位起；aeiou 无三十四连辅音。
        let result = WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDF", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaeaa 倒数第38位+起三十四连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf 倒数第34位起，并列取最前。
        let result = WordbookEnglishLastQuattuortrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdffcaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 34 位起三十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
