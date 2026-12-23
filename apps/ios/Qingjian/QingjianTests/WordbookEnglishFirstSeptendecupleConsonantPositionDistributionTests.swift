//! 生词本英文单词首个十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptendecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstva 第1位起十七连辅音（bcdfghjklmnpqrstv）；abcdfghjklmnpqrstv、ebcdfghjklmnpqrstv 第2位起；aabcdfghjklmnpqrstv 第3位起；aeabcdfghjklmnpqrstv 第4位起；aeaabcdfghjklmnpqrstv 第5位起；ababa 无十七连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSeptendecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstva", "abcdfghjklmnpqrstv", "ebcdfghjklmnpqrstv", "aabcdfghjklmnpqrstv", "aeabcdfghjklmnpqrstv", "aeaabcdfghjklmnpqrstv", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptendecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v 忽略连字符后 bcdfghjklmnpqrstv 第1位起十七连辅音；Skyxgzbklmnpqrstv 中 skyxgzbklmnpqrstv 十七连辅音（y 按辅音计）第1位起；aeiou 无十七连辅音。
        let result = WordbookEnglishFirstSeptendecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v", "Skyxgzbklmnpqrstv", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrstv 第5位起十七连辅音；bcdfghjklmnpqrstva 第1位起，并列取最前。
        let result = WordbookEnglishFirstSeptendecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrstv", "bcdfghjklmnpqrstva"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
