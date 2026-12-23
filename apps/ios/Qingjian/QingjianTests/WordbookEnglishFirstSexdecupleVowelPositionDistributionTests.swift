//! 生词本英文单词首个十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexdecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouab 第1位起十六连元音；baeiouaeiouaeioua、caeiouaeiouaeioua 第2位起；bbaeiouaeiouaeioua 第3位起；bcbaeiouaeiouaeioua 第4位起；bcbcaeiouaeiouaeioua 第5位起；bcdfg 无十六连元音；123 与空串无效。
        let result = WordbookEnglishFirstSexdecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouab", "baeiouaeiouaeioua", "caeiouaeiouaeioua", "bbaeiouaeiouaeioua", "bcbaeiouaeiouaeioua", "bcbcaeiouaeiouaeioua", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexdecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i-o-u-a 忽略连字符后 aeiouaeiouaeioua 第1位起十六连元音；AEIOUAEIOUAEIOUA 大写同样第1位起；bcdfg 无十六连元音。
        let result = WordbookEnglishFirstSexdecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i-o-u-a", "AEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bcbcaeiouaeiouaeioua 第5位起十六连元音；aeiouaeiouaeiouab 第1位起，并列取最前。
        let result = WordbookEnglishFirstSexdecupleVowelPositionDistribution(words: ["bcbcaeiouaeiouaeioua", "aeiouaeiouaeiouab"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
