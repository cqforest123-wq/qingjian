//! 生词本英文单词末个三十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第30位起三十连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfga、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfge 倒数第31位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgae 倒数第32位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaea 倒数第33位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第34位+起；ababa 无三十连辅音；123 与空串无效。
        let result = WordbookEnglishLastTrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfga", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfge", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 31 位起三十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第30位起三十连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFG 大写同样倒数第30位起；aeiou 无三十连辅音。
        let result = WordbookEnglishLastTrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第34位+起三十连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第30位起，并列取最前。
        let result = WordbookEnglishLastTrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 30 位起三十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
