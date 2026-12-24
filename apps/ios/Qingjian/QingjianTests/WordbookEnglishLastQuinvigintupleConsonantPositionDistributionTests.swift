//! 生词本英文单词末个二十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfg 倒数第25位起二十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfga、bcdfgbcdfgbcdfgbcdfgbcdfge 倒数第26位起；bcdfgbcdfgbcdfgbcdfgbcdfgae 倒数第27位起；bcdfgbcdfgbcdfgbcdfgbcdfgaea 倒数第28位起；bcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第29位+起；ababa 无二十五连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuinvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfga", "bcdfgbcdfgbcdfgbcdfgbcdfge", "bcdfgbcdfgbcdfgbcdfgbcdfgae", "bcdfgbcdfgbcdfgbcdfgbcdfgaea", "bcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 26 位起二十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfg 倒数第25位起二十五连辅音；BCDFGBCDFGBCDFGBCDFGBCDFG 大写同样倒数第25位起；aeiou 无二十五连辅音。
        let result = WordbookEnglishLastQuinvigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第29位+起二十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfg 倒数第25位起，并列取最前。
        let result = WordbookEnglishLastQuinvigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 25 位起二十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
