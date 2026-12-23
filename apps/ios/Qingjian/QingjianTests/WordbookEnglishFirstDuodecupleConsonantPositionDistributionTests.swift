//! 生词本英文单词首个十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuodecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpa 第1位起十二连辅音（bcdfghjklmnp）；abcdfghjklmnp、ebcdfghjklmnp 第2位起；aabcdfghjklmnpp 第3位起；aeabcdfghjklmnpp 第4位起；aeaabcdfghjklmnppp 第5位起；ababa 无十二连辅音；123 与空串无效。
        let result = WordbookEnglishFirstDuodecupleConsonantPositionDistribution(words: ["bcdfghjklmnpa", "abcdfghjklmnp", "ebcdfghjklmnp", "aabcdfghjklmnpp", "aeabcdfghjklmnpp", "aeaabcdfghjklmnppp", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuodecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p 忽略连字符后 bcdfghjklmnp 第1位起十二连辅音；Skyxgzbklmnp 中 skyxgzbklmnp 十二连辅音（y 按辅音计）第1位起；aeiou 无十二连辅音。
        let result = WordbookEnglishFirstDuodecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p", "Skyxgzbklmnp", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnppp 第5位起十二连辅音；bcdfghjklmnpa 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuodecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnppp", "bcdfghjklmnpa"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
