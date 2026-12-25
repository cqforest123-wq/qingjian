//! 生词本英文单词末个三十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemtrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishLastNovemtrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiob", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiobc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiobcd", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiobcdf", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 40 位起三十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemtrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastNovemtrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastNovemtrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiobcdf", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 39 位起三十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
