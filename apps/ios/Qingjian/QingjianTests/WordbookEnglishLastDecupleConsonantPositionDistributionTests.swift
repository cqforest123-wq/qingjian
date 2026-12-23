//! 生词本英文单词末个十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjklm 末个十连辅音 bcdfghjklm 倒数第10位起；abcdfghjklma、ebcdfghjklma 倒数第11位起；abcdfghjklmaa 倒数第12位起；abcdfghjklmaaa 倒数第13位起；abcdfghjklmaaaa 倒数第14位起；ababa 无十连辅音；123 与空串无效。
        let result = WordbookEnglishLastDecupleConsonantPositionDistribution(words: ["abcdfghjklm", "abcdfghjklma", "ebcdfghjklma", "abcdfghjklmaa", "abcdfghjklmaaa", "abcdfghjklmaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 11 位起十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m 忽略连字符后 bcdfghjklm 倒数第10位起十连辅音；Skyxgzbklm 中 skyxgzbklm 十连辅音（y 按辅音计）倒数第10位起；aeiou 无十连辅音。
        let result = WordbookEnglishLastDecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m", "Skyxgzbklm", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFourteenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklmaaaa 倒数第14位起十连辅音；abcdfghjklm 倒数第10位起，并列取最前。
        let result = WordbookEnglishLastDecupleConsonantPositionDistribution(words: ["abcdfghjklmaaaa", "abcdfghjklm"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 10 位起十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
