//! 生词本英文单词首个六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSextupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouab 第1位起六连元音（aeioua）；baeioua、caeioua 第2位起；bbaeioua 第3位起；bbbaeioua 第4位起；bbbbaeioua 第5位起；ababa 无六连元音；123 与空串无效。
        let result = WordbookEnglishFirstSextupleVowelPositionDistribution(words: ["aeiouab", "baeioua", "caeioua", "bbaeioua", "bbbaeioua", "bbbbaeioua", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSextupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a 忽略连字符后 aeioua 第1位起六连元音；queueia 中 ueueia 第2位起六连元音；sky 无六连元音（y 按辅音计）。
        let result = WordbookEnglishFirstSextupleVowelPositionDistribution(words: ["A-e-i-o-u-a", "queueia", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeioua 第5位起六连元音；aeiouab 第1位起，并列取最前。
        let result = WordbookEnglishFirstSextupleVowelPositionDistribution(words: ["bbbbaeioua", "aeiouab"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
