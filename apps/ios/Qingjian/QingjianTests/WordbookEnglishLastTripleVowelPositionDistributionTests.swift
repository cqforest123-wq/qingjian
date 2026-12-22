//! 生词本英文单词末个三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTripleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // baei（aei）、queue（末个三连元音 eue）倒数第 3 位起；aeib 倒数第 4 位起；aeibb 倒数第 5 位起；aeibbb 倒数第 6 位起；aeibbbb 倒数第 7 位起；ababa 无三连元音；123 与空串无效。
        let result = WordbookEnglishLastTripleVowelPositionDistribution(words: ["baei", "queue", "aeib", "aeibb", "aeibbb", "aeibbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 3 位起三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTripleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i 忽略连字符后 aei 倒数第 3 位起三连元音；baei-x 忽略连字符后 baeix，aei 倒数第 4 位起；sky 无三连元音（y 按辅音计）。
        let result = WordbookEnglishLastTripleVowelPositionDistribution(words: ["A-e-i", "baei-x", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSeventhFromEndPositionAndPeakTieUsesFirstBucket() {
        // aeibbbb 倒数第 7 位起三连元音；baei 倒数第 3 位起，并列取最前。
        let result = WordbookEnglishLastTripleVowelPositionDistribution(words: ["aeibbbb", "baei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 3 位起三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
