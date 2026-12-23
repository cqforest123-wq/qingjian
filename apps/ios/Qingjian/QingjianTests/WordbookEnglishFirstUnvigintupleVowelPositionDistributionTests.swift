//! 生词本英文单词首个二十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeioua 第1位起二十一连元音；baeiouaeiouaeiouaeioua、caeiouaeiouaeiouaeioua 第2位起；bcaeiouaeiouaeiouaeioua 第3位起；bcbaeiouaeiouaeiouaeioua 第4位起；bcbcaeiouaeiouaeiouaeioua 第5位+起；bcdfg 无二十一连元音；123 与空串无效。
        let result = WordbookEnglishFirstUnvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeioua", "baeiouaeiouaeiouaeioua", "caeiouaeiouaeiouaeioua", "bcaeiouaeiouaeiouaeioua", "bcbaeiouaeiouaeiouaeioua", "bcbcaeiouaeiouaeiouaeioua", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeioua 第1位起二十一连元音；AEIOUAEIOUAEIOUAEIOUA 大写同样第1位起；bcdfg 无二十一连元音。
        let result = WordbookEnglishFirstUnvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcbcaeiouaeiouaeiouaeioua 第5位+起二十一连元音；aeiouaeiouaeiouaeioua 第1位起，并列取最前。
        let result = WordbookEnglishFirstUnvigintupleVowelPositionDistribution(words: ["bcbcaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
