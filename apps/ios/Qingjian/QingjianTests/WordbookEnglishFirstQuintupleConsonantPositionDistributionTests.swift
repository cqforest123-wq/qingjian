//! 生词本英文单词首个五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfga 第1位起五连辅音（bcdfg）；abcdfg、ebcdfg 第2位起；aabcdfg 第3位起；aeabcdfg 第4位起；aeaabcdfg 第5位起；ababa 无五连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuintupleConsonantPositionDistribution(words: ["bcdfga", "abcdfg", "ebcdfg", "aabcdfg", "aeabcdfg", "aeaabcdfg", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g 忽略连字符后 bcdfg 第1位起五连辅音；Skyxg 中 skyxg 五连辅音（y 按辅音计）第1位起；aeiou 无五连辅音。
        let result = WordbookEnglishFirstQuintupleConsonantPositionDistribution(words: ["B-c-d-f-g", "Skyxg", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfg 第5位起五连辅音；bcdfga 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuintupleConsonantPositionDistribution(words: ["aeaabcdfg", "bcdfga"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
