//! 生词本英文单词首个十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUndecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeioua 第1位起十一连元音；baeiouaeioua、caeiouaeioua 第2位起；bbaeiouaeioua 第3位起；bbbaeiouaeioua 第4位起；bbbbaeiouaeioua 第5位起；ababa 无十一连元音；123 与空串无效。
        let result = WordbookEnglishFirstUndecupleVowelPositionDistribution(words: ["aeiouaeioua", "baeiouaeioua", "caeiouaeioua", "bbaeiouaeioua", "bbbaeiouaeioua", "bbbbaeiouaeioua", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUndecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a 忽略连字符后 aeiouaeioua 第1位起十一连元音；queueiaeioua 中 ueueiaeioua 第2位起十一连元音；sky 无十一连元音（y 按辅音计）。
        let result = WordbookEnglishFirstUndecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a", "queueiaeioua", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeioua 第5位起十一连元音；aeiouaeioua 第1位起，并列取最前。
        let result = WordbookEnglishFirstUndecupleVowelPositionDistribution(words: ["bbbbaeiouaeioua", "aeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
