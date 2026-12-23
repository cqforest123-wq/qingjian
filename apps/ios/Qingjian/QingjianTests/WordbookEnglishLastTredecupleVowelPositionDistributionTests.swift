//! 生词本英文单词末个十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTredecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // baeiouaeiouaei 末个十三连元音 aeiouaeiouaei 倒数第13位起；aeiouaeiouaeib、eaeiouaeiouaeib 倒数第14位起；aeiouaeiouaeibb 倒数第15位起；aeiouaeiouaeibbb 倒数第16位起；aeiouaeiouaeibbbb 倒数第17位起；ababa 无十三连元音；123 与空串无效。
        let result = WordbookEnglishLastTredecupleVowelPositionDistribution(words: ["baeiouaeiouaei", "aeiouaeiouaeib", "eaeiouaeiouaeib", "aeiouaeiouaeibb", "aeiouaeiouaeibbb", "aeiouaeiouaeibbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 14 位起十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTredecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i 忽略连字符后 aeiouaeiouaei 倒数第13位起十三连元音；queueiaeiouaei 中 ueueiaeiouaei 十三连元音倒数第13位起；sky 无十三连元音（y 按辅音计）。
        let result = WordbookEnglishLastTredecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i", "queueiaeiouaei", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSeventeenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeibbbb 倒数第17位起十三连元音；baeiouaeiouaei 倒数第13位起，并列取最前。
        let result = WordbookEnglishLastTredecupleVowelPositionDistribution(words: ["aeiouaeiouaeibbbb", "baeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 13 位起十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
