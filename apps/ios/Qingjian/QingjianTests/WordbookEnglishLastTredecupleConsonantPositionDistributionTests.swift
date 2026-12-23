//! 生词本英文单词末个十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTredecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjklmnpqq 末个十三连辅音 bcdfghjklmnpq 倒数第13位起；abcdfghjklmnpqqqa、ebcdfghjklmnpqqa 倒数第14位起；abcdfghjklmnpqqqaa 倒数第15位起；abcdfghjklmnpqqqaaa 倒数第16位起；abcdfghjklmnpqqqaaaa 倒数第17位起；ababa 无十三连辅音；123 与空串无效。
        let result = WordbookEnglishLastTredecupleConsonantPositionDistribution(words: ["abcdfghjklmnpqq", "abcdfghjklmnpqqqa", "ebcdfghjklmnpqqa", "abcdfghjklmnpqqqaa", "abcdfghjklmnpqqqaaa", "abcdfghjklmnpqqqaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 14 位起十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTredecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q 忽略连字符后 bcdfghjklmnpq 倒数第13位起十三连辅音；Skyxgzbklmnpq 中 skyxgzbklmnpq 十三连辅音（y 按辅音计）倒数第13位起；aeiou 无十三连辅音。
        let result = WordbookEnglishLastTredecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q", "Skyxgzbklmnpq", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSeventeenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklmnpqqqaaaa 倒数第17位起十三连辅音；abcdfghjklmnpqq 倒数第13位起，并列取最前。
        let result = WordbookEnglishLastTredecupleConsonantPositionDistribution(words: ["abcdfghjklmnpqqqaaaa", "abcdfghjklmnpqq"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 13 位起十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
