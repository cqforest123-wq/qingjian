//! 生词本英文单词末个二十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeioua 倒数第26位起二十六连元音；aeiouaeiouaeiouaeiouaeiouab、aeiouaeiouaeiouaeiouaeiouac 倒数第27位起；aeiouaeiouaeiouaeiouaeiouabc 倒数第28位起；aeiouaeiouaeiouaeiouaeiouabcb 倒数第29位起；aeiouaeiouaeiouaeiouaeiouabcbb 倒数第30位+起；ababa 无二十六连元音；123 与空串无效。
        let result = WordbookEnglishLastSexvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeiouab", "aeiouaeiouaeiouaeiouaeiouac", "aeiouaeiouaeiouaeiouaeiouabc", "aeiouaeiouaeiouaeiouaeiouabcb", "aeiouaeiouaeiouaeiouaeiouabcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 27 位起二十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeiouaeioua 倒数第26位起二十六连元音；AEIOUAEIOUAEIOUAEIOUAEIOUA 大写同样倒数第26位起；bcdfg 无二十六连元音。
        let result = WordbookEnglishLastSexvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouabcbb 倒数第30位+起二十六连元音；aeiouaeiouaeiouaeiouaeioua 倒数第26位起，并列取最前。
        let result = WordbookEnglishLastSexvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouabcbb", "aeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 26 位起二十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
