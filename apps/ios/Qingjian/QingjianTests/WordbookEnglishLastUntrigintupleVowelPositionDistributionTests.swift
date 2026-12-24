//! 生词本英文单词末个三十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUntrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeioua 倒数第31位起三十一连元音；aeiouaeiouaeiouaeiouaeiouaeiouab、aeiouaeiouaeiouaeiouaeiouaeiouac 倒数第32位起；aeiouaeiouaeiouaeiouaeiouaeiouabb 倒数第33位起；aeiouaeiouaeiouaeiouaeiouaeiouabbb 倒数第34位起；aeiouaeiouaeiouaeiouaeiouaeiouabbbb 倒数第35位+起；ababa 无三十一连元音；123 与空串无效。
        let result = WordbookEnglishLastUntrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeiouaeiouab", "aeiouaeiouaeiouaeiouaeiouaeiouac", "aeiouaeiouaeiouaeiouaeiouaeiouabb", "aeiouaeiouaeiouaeiouaeiouaeiouabbb", "aeiouaeiouaeiouaeiouaeiouaeiouabbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 32 位起三十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUntrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeioua 倒数第31位起三十一连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA 大写同样倒数第31位起；bcdfg 无三十一连元音。
        let result = WordbookEnglishLastUntrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiouabbbb 倒数第35位+起三十一连元音；aeiouaeiouaeiouaeiouaeiouaeioua 倒数第31位起，并列取最前。
        let result = WordbookEnglishLastUntrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouabbbb", "aeiouaeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 31 位起三十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
