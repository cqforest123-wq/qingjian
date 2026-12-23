//! 生词本英文单词末个十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUndecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjklmn 末个十一连辅音 bcdfghjklmn 倒数第11位起；abcdfghjklmna、ebcdfghjklmna 倒数第12位起；abcdfghjklmnaa 倒数第13位起；abcdfghjklmnaaa 倒数第14位起；abcdfghjklmnaaaa 倒数第15位起；ababa 无十一连辅音；123 与空串无效。
        let result = WordbookEnglishLastUndecupleConsonantPositionDistribution(words: ["abcdfghjklmn", "abcdfghjklmna", "ebcdfghjklmna", "abcdfghjklmnaa", "abcdfghjklmnaaa", "abcdfghjklmnaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 12 位起十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUndecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n 忽略连字符后 bcdfghjklmn 倒数第11位起十一连辅音；Skyxgzbklmn 中 skyxgzbklmn 十一连辅音（y 按辅音计）倒数第11位起；aeiou 无十一连辅音。
        let result = WordbookEnglishLastUndecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n", "Skyxgzbklmn", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifteenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklmnaaaa 倒数第15位起十一连辅音；abcdfghjklmn 倒数第11位起，并列取最前。
        let result = WordbookEnglishLastUndecupleConsonantPositionDistribution(words: ["abcdfghjklmnaaaa", "abcdfghjklmn"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 11 位起十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
