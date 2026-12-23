//! 生词本英文单词首个十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiou 第1位起十连元音；baeiouaeiou、caeiouaeiou 第2位起；bbaeiouaeiou 第3位起；bbbaeiouaeiou 第4位起；bbbbaeiouaeiou 第5位起；ababa 无十连元音；123 与空串无效。
        let result = WordbookEnglishFirstDecupleVowelPositionDistribution(words: ["aeiouaeiou", "baeiouaeiou", "caeiouaeiou", "bbaeiouaeiou", "bbbaeiouaeiou", "bbbbaeiouaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u 忽略连字符后 aeiouaeiou 第1位起十连元音；queueiaeiou 中 ueueiaeiou 第2位起十连元音；sky 无十连元音（y 按辅音计）。
        let result = WordbookEnglishFirstDecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u", "queueiaeiou", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiou 第5位起十连元音；aeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstDecupleVowelPositionDistribution(words: ["bbbbaeiouaeiou", "aeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
