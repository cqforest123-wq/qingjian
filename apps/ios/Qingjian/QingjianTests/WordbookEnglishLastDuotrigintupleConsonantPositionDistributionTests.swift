//! 生词本英文单词末个三十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuotrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第32位起三十二连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcca、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcce 倒数第33位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccae 倒数第34位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaea 倒数第35位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa 倒数第36位+起；ababa 无三十二连辅音；123 与空串无效。
        let result = WordbookEnglishLastDuotrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcca", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcce", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 33 位起三十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuotrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第32位起三十二连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC 大写同样倒数第32位起；aeiou 无三十二连辅音。
        let result = WordbookEnglishLastDuotrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa 倒数第36位+起三十二连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第32位起，并列取最前。
        let result = WordbookEnglishLastDuotrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 32 位起三十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
