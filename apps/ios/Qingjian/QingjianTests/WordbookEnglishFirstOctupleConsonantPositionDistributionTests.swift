//! 生词本英文单词首个八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjka 第1位起八连辅音（bcdfghjk）；abcdfghjk、ebcdfghjk 第2位起；aabcdfghjk 第3位起；aeabcdfghjk 第4位起；aeaabcdfghjk 第5位起；ababa 无八连辅音；123 与空串无效。
        let result = WordbookEnglishFirstOctupleConsonantPositionDistribution(words: ["bcdfghjka", "abcdfghjk", "ebcdfghjk", "aabcdfghjk", "aeabcdfghjk", "aeaabcdfghjk", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k 忽略连字符后 bcdfghjk 第1位起八连辅音；Skyxgzbk 中 skyxgzbk 八连辅音（y 按辅音计）第1位起；aeiou 无八连辅音。
        let result = WordbookEnglishFirstOctupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k", "Skyxgzbk", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjk 第5位起八连辅音；bcdfghjka 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctupleConsonantPositionDistribution(words: ["aeaabcdfghjk", "bcdfghjka"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
