//! 生词本英文单词首个十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuindecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiou 第1位起十五连元音；baeiouaeiouaeiou、caeiouaeiouaeiou 第2位起；bbaeiouaeiouaeiou 第3位起；bbbaeiouaeiouaeiou 第4位起；bbbbaeiouaeiouaeiou 第5位起；ababa 无十五连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuindecupleVowelPositionDistribution(words: ["aeiouaeiouaeiou", "baeiouaeiouaeiou", "caeiouaeiouaeiou", "bbaeiouaeiouaeiou", "bbbaeiouaeiouaeiou", "bbbbaeiouaeiouaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuindecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i-o-u 忽略连字符后 aeiouaeiouaeiou 第1位起十五连元音；queueiaeiouaeiou 中 ueueiaeiouaeiou 第2位起十五连元音；sky 无十五连元音（y 按辅音计）。
        let result = WordbookEnglishFirstQuindecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i-o-u", "queueiaeiouaeiou", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiou 第5位起十五连元音；aeiouaeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuindecupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiou", "aeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
