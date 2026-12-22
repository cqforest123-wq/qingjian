//! 生词本英文单词首个七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouae 第1位起七连元音；baeiouae、caeiouae 第2位起；bbaeiouae 第3位起；bbbaeiouae 第4位起；bbbbaeiouae 第5位起；ababa 无七连元音；123 与空串无效。
        let result = WordbookEnglishFirstSeptupleVowelPositionDistribution(words: ["aeiouae", "baeiouae", "caeiouae", "bbaeiouae", "bbbaeiouae", "bbbbaeiouae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e 忽略连字符后 aeiouae 第1位起七连元音；queueiae 中 ueueiae 第2位起七连元音；sky 无七连元音（y 按辅音计）。
        let result = WordbookEnglishFirstSeptupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e", "queueiae", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouae 第5位起七连元音；aeiouae 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptupleVowelPositionDistribution(words: ["bbbbaeiouae", "aeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
