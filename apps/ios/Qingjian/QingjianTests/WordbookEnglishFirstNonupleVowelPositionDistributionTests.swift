//! 生词本英文单词首个九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNonupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeio 第1位起九连元音；baeiouaeio、caeiouaeio 第2位起；bbaeiouaeio 第3位起；bbbaeiouaeio 第4位起；bbbbaeiouaeio 第5位起；ababa 无九连元音；123 与空串无效。
        let result = WordbookEnglishFirstNonupleVowelPositionDistribution(words: ["aeiouaeio", "baeiouaeio", "caeiouaeio", "bbaeiouaeio", "bbbaeiouaeio", "bbbbaeiouaeio", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNonupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o 忽略连字符后 aeiouaeio 第1位起九连元音；queueiaeio 中 ueueiaeio 第2位起九连元音；sky 无九连元音（y 按辅音计）。
        let result = WordbookEnglishFirstNonupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o", "queueiaeio", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeio 第5位起九连元音；aeiouaeio 第1位起，并列取最前。
        let result = WordbookEnglishFirstNonupleVowelPositionDistribution(words: ["bbbbaeiouaeio", "aeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
