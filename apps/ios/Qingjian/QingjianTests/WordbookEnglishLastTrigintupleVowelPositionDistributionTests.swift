//! 生词本英文单词末个三十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiou 倒数第30位起三十连元音；aeiouaeiouaeiouaeiouaeiouaeioub、aeiouaeiouaeiouaeiouaeiouaeiouc 倒数第31位起；aeiouaeiouaeiouaeiouaeiouaeioubb 倒数第32位起；aeiouaeiouaeiouaeiouaeiouaeioubbb 倒数第33位起；aeiouaeiouaeiouaeiouaeiouaeioubbbb 倒数第34位+起；ababa 无三十连元音；123 与空串无效。
        let result = WordbookEnglishLastTrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiouaeioub", "aeiouaeiouaeiouaeiouaeiouaeiouc", "aeiouaeiouaeiouaeiouaeiouaeioubb", "aeiouaeiouaeiouaeiouaeiouaeioubbb", "aeiouaeiouaeiouaeiouaeiouaeioubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 31 位起三十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiou 倒数第30位起三十连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOU 大写同样倒数第30位起；bcdfg 无三十连元音。
        let result = WordbookEnglishLastTrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeioubbbb 倒数第34位+起三十连元音；aeiouaeiouaeiouaeiouaeiouaeiou 倒数第30位起，并列取最前。
        let result = WordbookEnglishLastTrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeioubbbb", "aeiouaeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 30 位起三十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
