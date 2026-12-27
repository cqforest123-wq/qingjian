//! 生词本英文单词末个五十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuquinquagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishLastDuquinquagintupleVowelPositionDistribution(words: [
            "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaebc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaebcd", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaebcdf", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 53 位起五十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastDuquinquagintupleVowelPositionDistribution(words: [
            "A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAE", "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastDuquinquagintupleVowelPositionDistribution(words: [
            "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaebcdf"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 52 位起五十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
