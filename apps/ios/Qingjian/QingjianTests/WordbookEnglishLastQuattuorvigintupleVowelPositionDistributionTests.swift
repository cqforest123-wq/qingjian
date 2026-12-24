//! 生词本英文单词末个二十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeio 倒数第24位起二十四连元音；aeiouaeiouaeiouaeiouaeiob、aeiouaeiouaeiouaeiouaeioc 倒数第25位起；aeiouaeiouaeiouaeiouaeiobc 倒数第26位起；aeiouaeiouaeiouaeiouaeiobcb 倒数第27位起；aeiouaeiouaeiouaeiouaeiobcbb 倒数第28位+起；ababa 无二十四连元音；123 与空串无效。
        let result = WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiob", "aeiouaeiouaeiouaeiouaeioc", "aeiouaeiouaeiouaeiouaeiobc", "aeiouaeiouaeiouaeiouaeiobcb", "aeiouaeiouaeiouaeiouaeiobcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 25 位起二十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeiouaeio 倒数第24位起二十四连元音；AEIOUAEIOUAEIOUAEIOUAEIO 大写同样倒数第24位起；bcdfg 无二十四连元音。
        let result = WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiobcbb 倒数第28位+起二十四连元音；aeiouaeiouaeiouaeiouaeio 倒数第24位起，并列取最前。
        let result = WordbookEnglishLastQuattuorvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiobcbb", "aeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 24 位起二十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
