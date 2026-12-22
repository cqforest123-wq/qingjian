//! 生词本英文单词末个五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfg 末个五连辅音 bcdfg 倒数第5位起；abcdfga、ebcdfga 倒数第6位起；aabcdfgaa 倒数第7位起；abcdfgaaa 倒数第8位起；abcdfgaaaa 倒数第9位起；ababa 无五连辅音；123 与空串无效。
        let result = WordbookEnglishLastQuintupleConsonantPositionDistribution(words: ["abcdfg", "abcdfga", "ebcdfga", "aabcdfgaa", "abcdfgaaa", "abcdfgaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 6 位起五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g 忽略连字符后 bcdfg 倒数第5位起五连辅音；Skyxg 中 skyxg 五连辅音（y 按辅音计）倒数第5位起；aeiou 无五连辅音。
        let result = WordbookEnglishLastQuintupleConsonantPositionDistribution(words: ["B-c-d-f-g", "Skyxg", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testNinthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfgaaaa 倒数第9位起五连辅音；abcdfg 倒数第5位起，并列取最前。
        let result = WordbookEnglishLastQuintupleConsonantPositionDistribution(words: ["abcdfgaaaa", "abcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 5 位起五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
