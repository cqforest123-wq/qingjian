//! 生词本英文单词末个二十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTrevigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcd 倒数第23位起二十三连辅音；bcdfgbcdfgbcdfgbcdfgbcda、bcdfgbcdfgbcdfgbcdfgbcde 倒数第24位起；bcdfgbcdfgbcdfgbcdfgbcdae 倒数第25位起；bcdfgbcdfgbcdfgbcdfgbcdaea 倒数第26位起；bcdfgbcdfgbcdfgbcdfgbcdaeaa 倒数第27位+起；ababa 无二十三连辅音；123 与空串无效。
        let result = WordbookEnglishLastTrevigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcd", "bcdfgbcdfgbcdfgbcdfgbcda", "bcdfgbcdfgbcdfgbcdfgbcde", "bcdfgbcdfgbcdfgbcdfgbcdae", "bcdfgbcdfgbcdfgbcdfgbcdaea", "bcdfgbcdfgbcdfgbcdfgbcdaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 24 位起二十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTrevigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcd 倒数第23位起二十三连辅音；BCDFGBCDFGBCDFGBCDFGBCD 大写同样倒数第23位起；aeiou 无二十三连辅音。
        let result = WordbookEnglishLastTrevigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D", "BCDFGBCDFGBCDFGBCDFGBCD", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdaeaa 倒数第27位+起二十三连辅音；bcdfgbcdfgbcdfgbcdfgbcd 倒数第23位起，并列取最前。
        let result = WordbookEnglishLastTrevigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdaeaa", "bcdfgbcdfgbcdfgbcdfgbcd"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 23 位起二十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
