//! 生词本英文单词首个十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuordecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqqa 第1位起十四连辅音（bcdfghjklmnpqr）；abcdfghjklmnpqq、ebcdfghjklmnpqq 第2位起；aabcdfghjklmnpqqqq 第3位起；aeabcdfghjklmnpqqqq 第4位起；aeaabcdfghjklmnpqqqqq 第5位起；ababa 无十四连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqqa", "abcdfghjklmnpqq", "ebcdfghjklmnpqq", "aabcdfghjklmnpqqqq", "aeabcdfghjklmnpqqqq", "aeaabcdfghjklmnpqqqqq", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q 忽略连字符后 bcdfghjklmnpq 第1位起十四连辅音；Skyxgzbklmnpq 中 skyxgzbklmnpqr 十四连辅音（y 按辅音计）第1位起；aeiou 无十四连辅音。
        let result = WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r", "Skyxgzbklmnpqr", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqqqqq 第5位起十四连辅音；bcdfghjklmnpqqa 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuattuordecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqqqqq", "bcdfghjklmnpqqa"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
