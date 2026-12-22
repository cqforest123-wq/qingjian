//! 生词本英文单词首个九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNonupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjkla 第1位起九连辅音（bcdfghjkl）；abcdfghjkl、ebcdfghjkl 第2位起；aabcdfghjkl 第3位起；aeabcdfghjkl 第4位起；aeaabcdfghjkl 第5位起；ababa 无九连辅音；123 与空串无效。
        let result = WordbookEnglishFirstNonupleConsonantPositionDistribution(words: ["bcdfghjkla", "abcdfghjkl", "ebcdfghjkl", "aabcdfghjkl", "aeabcdfghjkl", "aeaabcdfghjkl", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNonupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l 忽略连字符后 bcdfghjkl 第1位起九连辅音；Skyxgzbkl 中 skyxgzbkl 九连辅音（y 按辅音计）第1位起；aeiou 无九连辅音。
        let result = WordbookEnglishFirstNonupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l", "Skyxgzbkl", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjkl 第5位起九连辅音；bcdfghjkla 第1位起，并列取最前。
        let result = WordbookEnglishFirstNonupleConsonantPositionDistribution(words: ["aeaabcdfghjkl", "bcdfghjkla"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
