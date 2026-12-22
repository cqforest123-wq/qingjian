//! 生词本英文单词首个八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaei 第1位起八连元音；baeiouaei、caeiouaei 第2位起；bbaeiouaei 第3位起；bbbaeiouaei 第4位起；bbbbaeiouaei 第5位起；ababa 无八连元音；123 与空串无效。
        let result = WordbookEnglishFirstOctupleVowelPositionDistribution(words: ["aeiouaei", "baeiouaei", "caeiouaei", "bbaeiouaei", "bbbaeiouaei", "bbbbaeiouaei", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i 忽略连字符后 aeiouaei 第1位起八连元音；queueiaei 中 ueueiaei 第2位起八连元音；sky 无八连元音（y 按辅音计）。
        let result = WordbookEnglishFirstOctupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i", "queueiaei", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaei 第5位起八连元音；aeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctupleVowelPositionDistribution(words: ["bbbbaeiouaei", "aeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
