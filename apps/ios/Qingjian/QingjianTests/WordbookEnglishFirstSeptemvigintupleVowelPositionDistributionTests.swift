//! 生词本英文单词首个二十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptemvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouae 第1位起二十七连元音；baeiouaeiouaeiouaeiouaeiouae、caeiouaeiouaeiouaeiouaeiouae 第2位起；bbaeiouaeiouaeiouaeiouaeiouae 第3位起；bbbaeiouaeiouaeiouaeiouaeiouae 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouae 第5位+起；ababa 无二十七连元音；123 与空串无效。
        let result = WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouae", "baeiouaeiouaeiouaeiouaeiouae", "caeiouaeiouaeiouaeiouaeiouae", "bbaeiouaeiouaeiouaeiouaeiouae", "bbbaeiouaeiouaeiouaeiouaeiouae", "bbbbaeiouaeiouaeiouaeiouaeiouae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouaeiouae 第1位起二十七连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAE 大写同样第1位起；bcdfg 无二十七连元音。
        let result = WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouae 第5位+起二十七连元音；aeiouaeiouaeiouaeiouaeiouae 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptemvigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
