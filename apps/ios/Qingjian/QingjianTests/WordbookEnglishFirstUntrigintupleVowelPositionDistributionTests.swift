//! 生词本英文单词首个三十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUntrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeioua 第1位起三十一连元音；baeiouaeiouaeiouaeiouaeiouaeioua、caeiouaeiouaeiouaeiouaeiouaeioua 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeioua 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeioua 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeioua 第5位+起；ababa 无三十一连元音；123 与空串无效。
        let result = WordbookEnglishFirstUntrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeioua", "baeiouaeiouaeiouaeiouaeiouaeioua", "caeiouaeiouaeiouaeiouaeiouaeioua", "bbaeiouaeiouaeiouaeiouaeiouaeioua", "bbbaeiouaeiouaeiouaeiouaeiouaeioua", "bbbbaeiouaeiouaeiouaeiouaeiouaeioua", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUntrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeioua 第1位起三十一连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA 大写同样第1位起；bcdfg 无三十一连元音。
        let result = WordbookEnglishFirstUntrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeioua 第5位+起三十一连元音；aeiouaeiouaeiouaeiouaeiouaeioua 第1位起，并列取最前。
        let result = WordbookEnglishFirstUntrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
