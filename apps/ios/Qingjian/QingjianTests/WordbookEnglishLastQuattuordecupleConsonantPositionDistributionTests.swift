//! 生词本英文单词末个十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuordecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjklmnpqrs 末个十四连辅音 cdfghjklmnpqrs 倒数第14位起；abcdfghjklmnpqrsa、ebcdfghjklmnpqrsa 倒数第15位起；abcdfghjklmnpqrsaa 倒数第16位起；abcdfghjklmnpqrsaaa 倒数第17位起；abcdfghjklmnpqrsaaaa 倒数第18位起；ababa 无十四连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuattuordecupleConsonantPositionDistribution(words: ["abcdfghjklmnpqrs", "abcdfghjklmnpqrsa", "ebcdfghjklmnpqrsa", "abcdfghjklmnpqrsaa", "abcdfghjklmnpqrsaaa", "abcdfghjklmnpqrsaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 15 位起十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuordecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r 忽略连字符后 bcdfghjklmnpqr 倒数第14位起十四连辅音；Skyxgzbklmnpqr 中 skyxgzbklmnpqr 十四连辅音（y 按辅音计）倒数第14位起；aeiou 无十四连辅音。
        let result = WordbookEnglishLastQuattuordecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r", "Skyxgzbklmnpqr", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEighteenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjklmnpqrsaaaa 倒数第18位起十四连辅音；abcdfghjklmnpqrs 倒数第14位起，并列取最前。
        let result = WordbookEnglishLastQuattuordecupleConsonantPositionDistribution(words: ["abcdfghjklmnpqrsaaaa", "abcdfghjklmnpqrs"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 14 位起十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
