//! 生词本英文单词首个五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeioub 第1位起五连元音（aeiou）；baeiou、caeiou 第2位起；bbaeiou 第3位起；bbbaeiou 第4位起；bbbbaeiou 第5位起；ababa 无五连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuintupleVowelPositionDistribution(words: ["aeioub", "baeiou", "caeiou", "bbaeiou", "bbbaeiou", "bbbbaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u 忽略连字符后 aeiou 第1位起五连元音；queueing 中 ueuei 第2位起五连元音；sky 无五连元音（y 按辅音计）。
        let result = WordbookEnglishFirstQuintupleVowelPositionDistribution(words: ["A-e-i-o-u", "queueing", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiou 第5位起五连元音；aeioub 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuintupleVowelPositionDistribution(words: ["bbbbaeiou", "aeioub"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
