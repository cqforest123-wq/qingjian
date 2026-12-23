//! 生词本英文单词末个十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUndecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeioua 末个十一连元音倒数第11位起；aeiouaeiouab、baeiouaeiouab 倒数第12位起；aeiouaeiouabb 倒数第13位起；aeiouaeiouabbb 倒数第14位起；aeiouaeiouabbbb 倒数第15位起；ababa 无十一连元音；123 与空串无效。
        let result = WordbookEnglishLastUndecupleVowelPositionDistribution(words: ["aeiouaeioua", "aeiouaeiouab", "baeiouaeiouab", "aeiouaeiouabb", "aeiouaeiouabbb", "aeiouaeiouabbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 12 位起十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUndecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a 忽略连字符后 aeiouaeioua 倒数第11位起十一连元音；queueiaeioua 中 ueueiaeioua 十一连元音倒数第11位起；sky 无十一连元音（y 按辅音计）。
        let result = WordbookEnglishLastUndecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a", "queueiaeioua", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiouabbbb 倒数第15位起十一连元音；aeiouaeioua 倒数第11位起，并列取最前。
        let result = WordbookEnglishLastUndecupleVowelPositionDistribution(words: ["aeiouaeiouabbbb", "aeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 11 位起十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
