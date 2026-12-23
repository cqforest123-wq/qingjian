//! 生词本英文单词末个九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNonupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeio 末个九连元音倒数第9位起；aeiouaeiob、oaeiouaeiob 倒数第10位起；aeiouaeiobb 倒数第11位起；aeiouaeiobbb 倒数第12位起；aeiouaeiobbbb 倒数第13位起；ababa 无九连元音；123 与空串无效。
        let result = WordbookEnglishLastNonupleVowelPositionDistribution(words: ["aeiouaeio", "aeiouaeiob", "oaeiouaeiob", "aeiouaeiobb", "aeiouaeiobbb", "aeiouaeiobbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 10 位起九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNonupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o 忽略连字符后 aeiouaeio 倒数第9位起九连元音；queueiaeio 中 ueueiaeio 九连元音倒数第9位起；sky 无九连元音（y 按辅音计）。
        let result = WordbookEnglishLastNonupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o", "queueiaeio", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testThirteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiobbbb 倒数第13位起九连元音；aeiouaeio 倒数第9位起，并列取最前。
        let result = WordbookEnglishLastNonupleVowelPositionDistribution(words: ["aeiouaeiobbbb", "aeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 9 位起九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
