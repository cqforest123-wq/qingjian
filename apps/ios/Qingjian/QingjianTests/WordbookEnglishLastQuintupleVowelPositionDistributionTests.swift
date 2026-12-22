//! 生词本英文单词末个五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiou 末个五连元音 aeiou 倒数第5位起；aeioub、uaeioub 倒数第6位起；baeioubb 倒数第7位起；aeioubbb 倒数第8位起；aeioubbbb 倒数第9位起；ababa 无五连元音；123 与空串无效。
        let result = WordbookEnglishLastQuintupleVowelPositionDistribution(words: ["aeiou", "aeioub", "uaeioub", "baeioubb", "aeioubbb", "aeioubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 6 位起五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u 忽略连字符后 aeiou 倒数第5位起五连元音；queueing 中末个五连元音 ueuei 倒数第7位起；sky 无五连元音（y 按辅音计）。
        let result = WordbookEnglishLastQuintupleVowelPositionDistribution(words: ["A-e-i-o-u", "queueing", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testNinthFromEndAndPeakTieUsesFirstBucket() {
        // aeioubbbb 倒数第9位起五连元音；aeiou 倒数第5位起，并列取最前。
        let result = WordbookEnglishLastQuintupleVowelPositionDistribution(words: ["aeioubbbb", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 5 位起五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
