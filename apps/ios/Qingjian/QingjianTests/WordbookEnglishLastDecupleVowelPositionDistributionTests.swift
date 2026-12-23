//! 生词本英文单词末个十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiou 末个十连元音倒数第10位起；aeiouaeioub、oaeiouaeioub 倒数第11位起；aeiouaeioubb 倒数第12位起；aeiouaeioubbb 倒数第13位起；aeiouaeioubbbb 倒数第14位起；ababa 无十连元音；123 与空串无效。
        let result = WordbookEnglishLastDecupleVowelPositionDistribution(words: ["aeiouaeiou", "aeiouaeioub", "oaeiouaeioub", "aeiouaeioubb", "aeiouaeioubbb", "aeiouaeioubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 11 位起十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u 忽略连字符后 aeiouaeiou 倒数第10位起十连元音；queueiaeiou 中 ueueiaeiou 十连元音倒数第10位起；sky 无十连元音（y 按辅音计）。
        let result = WordbookEnglishLastDecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u", "queueiaeiou", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFourteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeioubbbb 倒数第14位起十连元音；aeiouaeiou 倒数第10位起，并列取最前。
        let result = WordbookEnglishLastDecupleVowelPositionDistribution(words: ["aeiouaeioubbbb", "aeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 10 位起十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
