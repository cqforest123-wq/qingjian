//! 生词本英文单词首个十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklma 第1位起十连辅音（bcdfghjklm）；abcdfghjklm、ebcdfghjklm 第2位起；aabcdfghjklm 第3位起；aeabcdfghjklm 第4位起；aeaabcdfghjklm 第5位起；ababa 无十连辅音；123 与空串无效。
        let result = WordbookEnglishFirstDecupleConsonantPositionDistribution(words: ["bcdfghjklma", "abcdfghjklm", "ebcdfghjklm", "aabcdfghjklm", "aeabcdfghjklm", "aeaabcdfghjklm", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m 忽略连字符后 bcdfghjklm 第1位起十连辅音；Skyxgzbklm 中 skyxgzbklm 十连辅音（y 按辅音计）第1位起；aeiou 无十连辅音。
        let result = WordbookEnglishFirstDecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m", "Skyxgzbklm", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklm 第5位起十连辅音；bcdfghjklma 第1位起，并列取最前。
        let result = WordbookEnglishFirstDecupleConsonantPositionDistribution(words: ["aeaabcdfghjklm", "bcdfghjklma"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
