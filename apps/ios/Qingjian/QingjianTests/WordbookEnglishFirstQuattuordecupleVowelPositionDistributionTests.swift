//! 生词本英文单词首个十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuordecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeio 第1位起十四连元音；baeiouaeiouaeio、caeiouaeiouaeio 第2位起；bbaeiouaeiouaeio 第3位起；bbbaeiouaeiouaeio 第4位起；bbbbaeiouaeiouaeio 第5位起；ababa 无十四连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuattuordecupleVowelPositionDistribution(words: ["aeiouaeiouaeio", "baeiouaeiouaeio", "caeiouaeiouaeio", "bbaeiouaeiouaeio", "bbbaeiouaeiouaeio", "bbbbaeiouaeiouaeio", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuordecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i-o 忽略连字符后 aeiouaeiouaeio 第1位起十四连元音；queueiaeiouaeio 中 ueueiaeiouaeio 第2位起十四连元音；sky 无十四连元音（y 按辅音计）。
        let result = WordbookEnglishFirstQuattuordecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i-o", "queueiaeiouaeio", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeio 第5位起十四连元音；aeiouaeiouaeio 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuattuordecupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeio", "aeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
