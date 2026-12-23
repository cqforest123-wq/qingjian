//! 生词本英文单词首个二十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstVigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiou 第1位起二十连元音；baeiouaeiouaeiouaeiou、caeiouaeiouaeiouaeiou 第2位起；bcaeiouaeiouaeiouaeiou 第3位起；bcbaeiouaeiouaeiouaeiou 第4位起；bcbcaeiouaeiouaeiouaeiou 第5位+起；bcdfg 无二十连元音；123 与空串无效。
        let result = WordbookEnglishFirstVigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiou", "baeiouaeiouaeiouaeiou", "caeiouaeiouaeiouaeiou", "bcaeiouaeiouaeiouaeiou", "bcbaeiouaeiouaeiouaeiou", "bcbcaeiouaeiouaeiouaeiou", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstVigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiou 第1位起二十连元音；AEIOUAEIOUAEIOUAEIOU 大写同样第1位起；bcdfg 无二十连元音。
        let result = WordbookEnglishFirstVigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcbcaeiouaeiouaeiouaeiou 第5位+起二十连元音；aeiouaeiouaeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstVigintupleVowelPositionDistribution(words: ["bcbcaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
