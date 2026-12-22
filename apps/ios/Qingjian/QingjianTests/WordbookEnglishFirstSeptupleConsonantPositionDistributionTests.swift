//! 生词本英文单词首个七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghja 第1位起七连辅音（bcdfghj）；abcdfghj、ebcdfghj 第2位起；aabcdfghj 第3位起；aeabcdfghj 第4位起；aeaabcdfghj 第5位起；ababa 无七连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSeptupleConsonantPositionDistribution(words: ["bcdfghja", "abcdfghj", "ebcdfghj", "aabcdfghj", "aeabcdfghj", "aeaabcdfghj", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j 忽略连字符后 bcdfghj 第1位起七连辅音；Skyxgzb 中 skyxgzb 七连辅音（y 按辅音计）第1位起；aeiou 无七连辅音。
        let result = WordbookEnglishFirstSeptupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j", "Skyxgzb", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghj 第5位起七连辅音；bcdfghja 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptupleConsonantPositionDistribution(words: ["aeaabcdfghj", "bcdfghja"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
