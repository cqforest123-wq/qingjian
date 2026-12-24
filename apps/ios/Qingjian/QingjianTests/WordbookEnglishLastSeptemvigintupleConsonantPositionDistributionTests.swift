//! 生词本英文单词末个二十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptemvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第27位起二十七连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcca、bcdfgbcdfgbcdfgbcdfgbcdfgbcce 倒数第28位起；bcdfgbcdfgbcdfgbcdfgbcdfgbccae 倒数第29位起；bcdfgbcdfgbcdfgbcdfgbcdfgbccaea 倒数第30位起；bcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa 倒数第31位+起；ababa 无二十七连辅音；123 与空串无效。
        let result = WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbcca", "bcdfgbcdfgbcdfgbcdfgbcdfgbcce", "bcdfgbcdfgbcdfgbcdfgbcdfgbccae", "bcdfgbcdfgbcdfgbcdfgbcdfgbccaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 28 位起二十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第27位起二十七连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBC 大写同样倒数第27位起；aeiou 无二十七连辅音。
        let result = WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa 倒数第31位+起二十七连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbc 倒数第27位起，并列取最前。
        let result = WordbookEnglishLastSeptemvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbccaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 27 位起二十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
