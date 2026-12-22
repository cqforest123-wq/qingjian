//! 生词本英文单词首个六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSextupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfgha 第1位起六连辅音（bcdfgh）；abcdfgh、ebcdfgh 第2位起；aabcdfgh 第3位起；aeabcdfgh 第4位起；aeaabcdfgh 第5位起；ababa 无六连辅音；123 与空串无效。
        let result = WordbookEnglishFirstSextupleConsonantPositionDistribution(words: ["bcdfgha", "abcdfgh", "ebcdfgh", "aabcdfgh", "aeabcdfgh", "aeaabcdfgh", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSextupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h 忽略连字符后 bcdfgh 第1位起六连辅音；Skyxgz 中 skyxgz 六连辅音（y 按辅音计）第1位起；aeiou 无六连辅音。
        let result = WordbookEnglishFirstSextupleConsonantPositionDistribution(words: ["B-c-d-f-g-h", "Skyxgz", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfgh 第5位起六连辅音；bcdfgha 第1位起，并列取最前。
        let result = WordbookEnglishFirstSextupleConsonantPositionDistribution(words: ["aeaabcdfgh", "bcdfgha"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
