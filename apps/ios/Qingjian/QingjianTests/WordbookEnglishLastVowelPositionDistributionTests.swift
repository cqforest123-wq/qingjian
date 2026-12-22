//! 生词本英文单词末个元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // apple 末元音 e 倒1；baker e 倒2；abacus u 倒2；aeibc i 倒3；
        // ubcdf u 倒5；rhythm 无元音；123 与空串无效。
        let result = WordbookEnglishLastVowelPositionDistribution(words: ["apple", "baker", "abacus", "aeibc", "ubcdf", "rhythm", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 0, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "倒数第 2 位")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndYIsNotVowel() {
        // SKY 无元音；A-E! 末元音 e 倒1；Apple e 倒1；bcdfg 无元音。
        let result = WordbookEnglishLastVowelPositionDistribution(words: ["SKY", "A-E!", "Apple", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthOrLaterFromEndAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastVowelPositionDistribution(words: ["ubcdf", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 1 位")
        XCTAssertTrue(result.reconciles)
    }
}
