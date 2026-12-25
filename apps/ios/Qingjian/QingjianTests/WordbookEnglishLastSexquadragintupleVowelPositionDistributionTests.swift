//! 生词本英文单词末个四十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexquadragintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSexquadragintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioua", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouab", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouac", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouabc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouabcd", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouabcdf", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 47 位起四十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexquadragintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastSexquadragintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastSexquadragintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouabcdf", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 46 位起四十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
