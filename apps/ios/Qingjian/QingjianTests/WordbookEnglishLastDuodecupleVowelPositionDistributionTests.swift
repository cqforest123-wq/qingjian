//! 生词本英文单词末个十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuodecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouae 末个十二连元音 aeiouaeiouae 倒数第12位起；aeiouaeiouaeb、eiouaeiouaeab 倒数第13位起；aeiouaeiouaebb 倒数第14位起；aeiouaeiouaebbb 倒数第15位起；aeiouaeiouaebbbb 倒数第16位起；ababa 无十二连元音；123 与空串无效。
        let result = WordbookEnglishLastDuodecupleVowelPositionDistribution(words: ["aeiouaeiouae", "aeiouaeiouaeb", "eiouaeiouaeab", "aeiouaeiouaebb", "aeiouaeiouaebbb", "aeiouaeiouaebbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 13 位起十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuodecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e 忽略连字符后 aeiouaeiouae 倒数第12位起十二连元音；queueiaeiouae 中 ueueiaeiouae 十二连元音倒数第12位起；sky 无十二连元音（y 按辅音计）。
        let result = WordbookEnglishLastDuodecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e", "queueiaeiouae", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSixteenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaebbbb 倒数第16位起十二连元音；aeiouaeiouae 倒数第12位起，并列取最前。
        let result = WordbookEnglishLastDuodecupleVowelPositionDistribution(words: ["aeiouaeiouaebbbb", "aeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 12 位起十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
