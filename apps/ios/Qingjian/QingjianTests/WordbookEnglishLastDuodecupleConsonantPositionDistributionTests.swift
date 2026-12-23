//! 生词本英文单词末个十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuodecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjklmnp 末个十二连辅音 bcdfghjklmnp 倒数第12位起；abcdfghjklmnpa、ebcdfghjklmnpa 倒数第13位起；abcdfghjklmnpaa 倒数第14位起；abcdfghjklmnpaaa 倒数第15位起；abcdfghjklmnpaaaa 倒数第16位起；ababa 无十二连辅音；123 与空串无效。
        let result = WordbookEnglishLastDuodecupleConsonantPositionDistribution(words: ["abcdfghjklmnp", "abcdfghjklmnpa", "ebcdfghjklmnpa", "abcdfghjklmnpaa", "abcdfghjklmnpaaa", "abcdfghjklmnpaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 13 位起十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuodecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p 忽略连字符后 bcdfghjklmnp 倒数第12位起十二连辅音；Skyxgzbklmnp 中 skyxgzbklmnp 十二连辅音（y 按辅音计）倒数第12位起；aeiou 无十二连辅音。
        let result = WordbookEnglishLastDuodecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p", "Skyxgzbklmnp", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSixteenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklmnpaaaa 倒数第16位起十二连辅音；abcdfghjklmnp 倒数第12位起，并列取最前。
        let result = WordbookEnglishLastDuodecupleConsonantPositionDistribution(words: ["abcdfghjklmnpaaaa", "abcdfghjklmnp"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 12 位起十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
