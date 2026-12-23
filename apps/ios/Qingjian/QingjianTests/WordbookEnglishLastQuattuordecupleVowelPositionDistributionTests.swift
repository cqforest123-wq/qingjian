//! 生词本英文单词末个十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuordecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // baeiouaeiouaeio 末个十四连元音 aeiouaeiouaeio 倒数第14位起；aeiouaeiouaeiob、eaeiouaeiouaeiob 倒数第15位起；aeiouaeiouaeiobb 倒数第16位起；aeiouaeiouaeiobbb 倒数第17位起；aeiouaeiouaeiobbbb 倒数第18位起；ababa 无十四连元音；123 与空串无效。
        let result = WordbookEnglishLastQuattuordecupleVowelPositionDistribution(words: ["baeiouaeiouaeio", "aeiouaeiouaeiob", "eaeiouaeiouaeiob", "aeiouaeiouaeiobb", "aeiouaeiouaeiobbb", "aeiouaeiouaeiobbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 15 位起十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuordecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i-o 忽略连字符后 aeiouaeiouaeio 倒数第14位起十四连元音；queueiaeiouaeio 中 ueueiaeiouaeio 十四连元音倒数第14位起；sky 无十四连元音（y 按辅音计）。
        let result = WordbookEnglishLastQuattuordecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i-o", "queueiaeiouaeio", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEighteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiobbbb 倒数第18位起十四连元音；baeiouaeiouaeio 倒数第14位起，并列取最前。
        let result = WordbookEnglishLastQuattuordecupleVowelPositionDistribution(words: ["aeiouaeiouaeiobbbb", "baeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 14 位起十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
