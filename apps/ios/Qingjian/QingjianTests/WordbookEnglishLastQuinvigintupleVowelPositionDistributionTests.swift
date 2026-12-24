//! 生词本英文单词末个二十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiou 倒数第25位起二十五连元音；aeiouaeiouaeiouaeiouaeioub、aeiouaeiouaeiouaeiouaeiouc 倒数第26位起；aeiouaeiouaeiouaeiouaeioubc 倒数第27位起；aeiouaeiouaeiouaeiouaeioubcb 倒数第28位起；aeiouaeiouaeiouaeiouaeioubcbb 倒数第29位+起；ababa 无二十五连元音；123 与空串无效。
        let result = WordbookEnglishLastQuinvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeioub", "aeiouaeiouaeiouaeiouaeiouc", "aeiouaeiouaeiouaeiouaeioubc", "aeiouaeiouaeiouaeiouaeioubcb", "aeiouaeiouaeiouaeiouaeioubcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 26 位起二十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiou 倒数第25位起二十五连元音；AEIOUAEIOUAEIOUAEIOUAEIOU 大写同样倒数第25位起；bcdfg 无二十五连元音。
        let result = WordbookEnglishLastQuinvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeioubcbb 倒数第29位+起二十五连元音；aeiouaeiouaeiouaeiouaeiou 倒数第25位起，并列取最前。
        let result = WordbookEnglishLastQuinvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeioubcbb", "aeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 25 位起二十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
