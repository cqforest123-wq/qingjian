//! 生词本英文单词末个三十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquatrigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第35位起三十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfga、bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfge 倒数第36位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgae 倒数第37位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaea 倒数第38位起；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第39位+起；ababa 无三十五连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfga", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfge", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgae", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaea", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 36 位起三十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G 忽略连字符后 bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第35位起三十五连辅音；BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFG 大写同样倒数第35位起；aeiou 无三十五连辅音。
        let result = WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFG", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa 倒数第39位+起三十五连辅音；bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg 倒数第35位起，并列取最前。
        let result = WordbookEnglishLastQuinquatrigintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgaeaa", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 35 位起三十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
