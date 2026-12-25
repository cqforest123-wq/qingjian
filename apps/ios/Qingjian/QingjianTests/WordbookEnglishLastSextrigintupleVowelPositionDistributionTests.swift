//! 生词本英文单词末个三十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSextrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSextrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouab", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouac", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouabc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouabcd", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouabcdf", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 37 位起三十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSextrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastSextrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastSextrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouabcdf", "aeiouaeiouaeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 36 位起三十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
