//! 生词本英文单词首个二十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiou 第1位起二十五连元音；baeiouaeiouaeiouaeiouaeiou、caeiouaeiouaeiouaeiouaeiou 第2位起；bbaeiouaeiouaeiouaeiouaeiou 第3位起；bbbaeiouaeiouaeiouaeiouaeiou 第4位起；bbbbaeiouaeiouaeiouaeiouaeiou 第5位+起；ababa 无二十五连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuinvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiou", "baeiouaeiouaeiouaeiouaeiou", "caeiouaeiouaeiouaeiouaeiou", "bbaeiouaeiouaeiouaeiouaeiou", "bbbaeiouaeiouaeiouaeiouaeiou", "bbbbaeiouaeiouaeiouaeiouaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiou 第1位起二十五连元音；AEIOUAEIOUAEIOUAEIOUAEIOU 大写同样第1位起；bcdfg 无二十五连元音。
        let result = WordbookEnglishFirstQuinvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiou 第5位+起二十五连元音；aeiouaeiouaeiouaeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuinvigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
