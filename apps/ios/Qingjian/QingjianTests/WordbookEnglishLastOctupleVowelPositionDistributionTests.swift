//! 生词本英文单词末个八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaei 末个八连元音倒数第8位起；aeiouaeib、oaeiouaeib 倒数第9位起；aeiouaeibb 倒数第10位起；aeiouaeibbb 倒数第11位起；aeiouaeibbbb 倒数第12位起；ababa 无八连元音；123 与空串无效。
        let result = WordbookEnglishLastOctupleVowelPositionDistribution(words: ["aeiouaei", "aeiouaeib", "oaeiouaeib", "aeiouaeibb", "aeiouaeibbb", "aeiouaeibbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 9 位起八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i 忽略连字符后 aeiouaei 倒数第8位起八连元音；queueiaei 中 ueueiaei 八连元音倒数第8位起；sky 无八连元音（y 按辅音计）。
        let result = WordbookEnglishLastOctupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i", "queueiaei", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTwelfthFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaeibbbb 倒数第12位起八连元音；aeiouaei 倒数第8位起，并列取最前。
        let result = WordbookEnglishLastOctupleVowelPositionDistribution(words: ["aeiouaeibbbb", "aeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 8 位起八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
