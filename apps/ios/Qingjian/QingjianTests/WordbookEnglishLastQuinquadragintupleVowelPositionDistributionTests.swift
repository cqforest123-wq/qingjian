//! 生词本英文单词末个四十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquadragintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuinquadragintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioub", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioubc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioubcd", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioubcdf", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 46 位起四十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquadragintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastQuinquadragintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastQuinquadragintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioubcdf", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 45 位起四十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
