//! 生词本英文单词末个六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSextupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeioua 末个六连元音倒数第6位起；aeiouab、uaeiouab 倒数第7位起；aeiouabb 倒数第8位起；aeiouabbb 倒数第9位起；aeiouabbbb 倒数第10位起；ababa 无六连元音；123 与空串无效。
        let result = WordbookEnglishLastSextupleVowelPositionDistribution(words: ["aeioua", "aeiouab", "uaeiouab", "aeiouabb", "aeiouabbb", "aeiouabbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 7 位起六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSextupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a 忽略连字符后 aeioua 倒数第6位起六连元音；queueiab 中末个六连元音 ueueia 倒数第7位起；sky 无六连元音（y 按辅音计）。
        let result = WordbookEnglishLastSextupleVowelPositionDistribution(words: ["A-e-i-o-u-a", "queueiab", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTenthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouabbbb 倒数第10位起六连元音；aeioua 倒数第6位起，并列取最前。
        let result = WordbookEnglishLastSextupleVowelPositionDistribution(words: ["aeiouabbbb", "aeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 6 位起六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
