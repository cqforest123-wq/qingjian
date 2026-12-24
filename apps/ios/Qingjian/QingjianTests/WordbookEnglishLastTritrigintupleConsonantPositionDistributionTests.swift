//! 生词本英文单词末个三十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTritrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第33位起三十三连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdca、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdce 倒数第34位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcae 倒数第35位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaea 倒数第36位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaeaa 倒数第37位+起；ababa 无三十三连辅音；123 与空串无效。
        let result = WordbookEnglishLastTritrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcd", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdca", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdce", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 34 位起三十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTritrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第33位起三十三连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCD 大写同样倒数第33位起；aeiou 无三十三连辅音。
        let result = WordbookEnglishLastTritrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCD", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaeaa 倒数第37位+起三十三连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcd 倒数第33位起，并列取最前。
        let result = WordbookEnglishLastTritrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdcaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcd"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 33 位起三十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
