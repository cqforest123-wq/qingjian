//! 生词本英文单词首个二十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeio 第1位起二十九连元音；baeiouaeiouaeiouaeiouaeiouaeio、caeiouaeiouaeiouaeiouaeiouaeio 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeio 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeio 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeio 第5位+起；ababa 无二十九连元音；123 与空串无效。
        let result = WordbookEnglishFirstNovemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeio", "baeiouaeiouaeiouaeiouaeiouaeio", "caeiouaeiouaeiouaeiouaeiouaeio", "bbaeiouaeiouaeiouaeiouaeiouaeio", "bbbaeiouaeiouaeiouaeiouaeiouaeio", "bbbbaeiouaeiouaeiouaeiouaeiouaeio", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeio 第1位起二十九连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIO 大写同样第1位起；bcdfg 无二十九连元音。
        let result = WordbookEnglishFirstNovemvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeio 第5位+起二十九连元音；aeiouaeiouaeiouaeiouaeiouaeio 第1位起，并列取最前。
        let result = WordbookEnglishFirstNovemvigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
