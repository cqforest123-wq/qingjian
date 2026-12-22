//! 生词本英文单词末个四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuadrupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdf 末个四连辅音 bcdf 倒数第4位起；abcdfa、ebcdfa 倒数第5位起；aabcdfaa 倒数第6位起；abcdfaaa 倒数第7位起；abcdfaaaa 倒数第8位起；ababa 无四连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuadrupleConsonantPositionDistribution(words: ["abcdf", "abcdfa", "ebcdfa", "aabcdfaa", "abcdfaaa", "abcdfaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 5 位起四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuadrupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f 忽略连字符后 bcdf 倒数第4位起四连辅音；Skyx 中 skyx 四连辅音（y 按辅音计）倒数第4位起；aeiou 无四连辅音。
        let result = WordbookEnglishLastQuadrupleConsonantPositionDistribution(words: ["B-c-d-f", "Skyx", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEighthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfaaaa 倒数第8位起四连辅音；abcdf 倒数第4位起，并列取最前。
        let result = WordbookEnglishLastQuadrupleConsonantPositionDistribution(words: ["abcdfaaaa", "abcdf"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 4 位起四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
