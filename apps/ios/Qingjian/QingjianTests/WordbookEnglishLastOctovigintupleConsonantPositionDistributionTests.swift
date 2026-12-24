//! 生词本英文单词末个二十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctovigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第28位起二十八连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcda、bcdfgbcdfgbcdfgbcdfgbcdfgbcde 倒数第29位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdae 倒数第30位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdaea 倒数第31位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdaeaa 倒数第32位+起；ababa 无二十八连辅音；123 与空串无效。
        let result = WordbookEnglishLastOctovigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcd", "bcdfgbcdfgbcdfgbcdfgbcdfgbcda", "bcdfgbcdfgbcdfgbcdfgbcdfgbcde", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 29 位起二十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctovigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第28位起二十八连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCD 大写同样倒数第28位起；aeiou 无二十八连辅音。
        let result = WordbookEnglishLastOctovigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D", "BCDFGBCDFGBCDFGBCDFGBCDFGBCD", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdaeaa 倒数第32位+起二十八连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第28位起，并列取最前。
        let result = WordbookEnglishLastOctovigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcd"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 28 位起二十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
