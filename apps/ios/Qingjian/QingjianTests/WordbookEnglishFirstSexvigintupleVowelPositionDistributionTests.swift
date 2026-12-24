//! 生词本英文单词首个二十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeioua 第1位起二十六连元音；baeiouaeiouaeiouaeiouaeioua、caeiouaeiouaeiouaeiouaeioua 第2位起；bbaeiouaeiouaeiouaeiouaeioua 第3位起；bbbaeiouaeiouaeiouaeiouaeioua 第4位起；bbbbaeiouaeiouaeiouaeiouaeioua 第5位+起；ababa 无二十六连元音；123 与空串无效。
        let result = WordbookEnglishFirstSexvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeioua", "baeiouaeiouaeiouaeiouaeioua", "caeiouaeiouaeiouaeiouaeioua", "bbaeiouaeiouaeiouaeiouaeioua", "bbbaeiouaeiouaeiouaeiouaeioua", "bbbbaeiouaeiouaeiouaeiouaeioua", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeiouaeioua 第1位起二十六连元音；AEIOUAEIOUAEIOUAEIOUAEIOUA 大写同样第1位起；bcdfg 无二十六连元音。
        let result = WordbookEnglishFirstSexvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeioua 第5位+起二十六连元音；aeiouaeiouaeiouaeiouaeioua 第1位起，并列取最前。
        let result = WordbookEnglishFirstSexvigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
