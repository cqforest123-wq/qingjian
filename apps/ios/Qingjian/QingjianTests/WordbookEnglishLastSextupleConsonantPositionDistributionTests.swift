//! 生词本英文单词末个六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSextupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfgh 末个六连辅音 bcdfgh 倒数第6位起；abcdfgha、ebcdfgha 倒数第7位起；aabcdfghaa 倒数第8位起；abcdfghaaa 倒数第9位起；abcdfghaaaa 倒数第10位起；ababa 无六连辅音；123 与空串无效。
        let result = WordbookEnglishLastSextupleConsonantPositionDistribution(words: ["abcdfgh", "abcdfgha", "ebcdfgha", "aabcdfghaa", "abcdfghaaa", "abcdfghaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 7 位起六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSextupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h 忽略连字符后 bcdfgh 倒数第6位起六连辅音；Skyxgz 中 skyxgz 六连辅音（y 按辅音计）倒数第6位起；aeiou 无六连辅音。
        let result = WordbookEnglishLastSextupleConsonantPositionDistribution(words: ["B-c-d-f-g-h", "Skyxgz", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTenthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghaaaa 倒数第10位起六连辅音；abcdfgh 倒数第6位起，并列取最前。
        let result = WordbookEnglishLastSextupleConsonantPositionDistribution(words: ["abcdfghaaaa", "abcdfgh"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 6 位起六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
