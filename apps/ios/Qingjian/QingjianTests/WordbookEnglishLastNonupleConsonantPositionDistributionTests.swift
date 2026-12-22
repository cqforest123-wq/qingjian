//! 生词本英文单词末个九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNonupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjkl 末个九连辅音 bcdfghjkl 倒数第9位起；abcdfghjkla、ebcdfghjkla 倒数第10位起；abcdfghjklaa 倒数第11位起；abcdfghjklaaa 倒数第12位起；abcdfghjklaaaa 倒数第13位起；ababa 无九连辅音；123 与空串无效。
        let result = WordbookEnglishLastNonupleConsonantPositionDistribution(words: ["abcdfghjkl", "abcdfghjkla", "ebcdfghjkla", "abcdfghjklaa", "abcdfghjklaaa", "abcdfghjklaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 10 位起九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNonupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l 忽略连字符后 bcdfghjkl 倒数第9位起九连辅音；Skyxgzbkl 中 skyxgzbkl 九连辅音（y 按辅音计）倒数第9位起；aeiou 无九连辅音。
        let result = WordbookEnglishLastNonupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l", "Skyxgzbkl", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testThirteenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklaaaa 倒数第13位起九连辅音；abcdfghjkl 倒数第9位起，并列取最前。
        let result = WordbookEnglishLastNonupleConsonantPositionDistribution(words: ["abcdfghjklaaaa", "abcdfghjkl"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 9 位起九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
