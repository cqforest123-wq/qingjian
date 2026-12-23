//! 生词本英文单词末个二十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeioua 倒数第21位起二十一连元音；aeiouaeiouaeiouaeiouab、aeiouaeiouaeiouaeiouac 倒数第22位起；aeiouaeiouaeiouaeiouabc 倒数第23位起；aeiouaeiouaeiouaeiouabcb 倒数第24位起；aeiouaeiouaeiouaeiouabcbc 倒数第25位+起；bcdfg 无二十一连元音；123 与空串无效。
        let result = WordbookEnglishLastUnvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouab", "aeiouaeiouaeiouaeiouac", "aeiouaeiouaeiouaeiouabc", "aeiouaeiouaeiouaeiouabcb", "aeiouaeiouaeiouaeiouabcbc", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 22 位起二十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeioua 倒数第21位起二十一连元音；AEIOUAEIOUAEIOUAEIOUA 大写同样倒数第21位起；bcdfg 无二十一连元音。
        let result = WordbookEnglishLastUnvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouabcbc 倒数第25位+起二十一连元音；aeiouaeiouaeiouaeioua 倒数第21位起，并列取最前。
        let result = WordbookEnglishLastUnvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouabcbc", "aeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 21 位起二十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
