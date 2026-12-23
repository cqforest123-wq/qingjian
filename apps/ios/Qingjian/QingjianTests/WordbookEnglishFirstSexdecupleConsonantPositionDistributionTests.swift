//! 生词本英文单词首个十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexdecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrsta 第1位起十六连辅音（bcdfghjklmnpqrst）；abcdfghjklmnpqrst、ebcdfghjklmnpqrst 第2位起；aabcdfghjklmnpqrst 第3位起；aeabcdfghjklmnpqrst 第4位起；aeaabcdfghjklmnpqrst 第5位起；ababa 无十六连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSexdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrsta", "abcdfghjklmnpqrst", "ebcdfghjklmnpqrst", "aabcdfghjklmnpqrst", "aeabcdfghjklmnpqrst", "aeaabcdfghjklmnpqrst", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexdecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t 忽略连字符后 bcdfghjklmnpqrst 第1位起十六连辅音；Skyxgzbklmnpqrst 中 skyxgzbklmnpqrst 十六连辅音（y 按辅音计）第1位起；aeiou 无十六连辅音。
        let result = WordbookEnglishFirstSexdecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t", "Skyxgzbklmnpqrst", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrst 第5位起十六连辅音；bcdfghjklmnpqrsta 第1位起，并列取最前。
        let result = WordbookEnglishFirstSexdecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrst", "bcdfghjklmnpqrsta"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
