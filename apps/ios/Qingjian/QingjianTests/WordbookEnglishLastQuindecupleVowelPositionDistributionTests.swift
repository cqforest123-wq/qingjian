//! 生词本英文单词末个十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuindecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // baeiouaeiouaeiou 末个十五连元音 aeiouaeiouaeiou 倒数第15位起；aeiouaeiouaeioub、eaeiouaeiouaeioub 倒数第16位起；aeiouaeiouaeioubb 倒数第17位起；aeiouaeiouaeioubbb 倒数第18位起；aeiouaeiouaeioubbbb 倒数第19位起；ababa 无十五连元音；123 与空串无效。
        let result = WordbookEnglishLastQuindecupleVowelPositionDistribution(words: ["baeiouaeiouaeiou", "aeiouaeiouaeioub", "eaeiouaeiouaeioub", "aeiouaeiouaeioubb", "aeiouaeiouaeioubbb", "aeiouaeiouaeioubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 16 位起十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuindecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i-o-u 忽略连字符后 aeiouaeiouaeiou 倒数第15位起十五连元音；queueiaeiouaeiou 中 ueueiaeiouaeiou 十五连元音倒数第15位起；sky 无十五连元音（y 按辅音计）。
        let result = WordbookEnglishLastQuindecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i-o-u", "queueiaeiouaeiou", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testNineteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeioubbbb 倒数第19位起十五连元音；baeiouaeiouaeiou 倒数第15位起，并列取最前。
        let result = WordbookEnglishLastQuindecupleVowelPositionDistribution(words: ["aeiouaeiouaeioubbbb", "baeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 15 位起十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
