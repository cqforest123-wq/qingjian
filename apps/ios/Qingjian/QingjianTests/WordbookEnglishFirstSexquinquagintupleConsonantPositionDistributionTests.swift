//! 生词本英文单词首个五十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let consonants = "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"
        XCTAssertEqual(consonants.count, 56)
        let result = WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: [consonants, "a" + consonants, "e" + consonants, "ae" + consonants, "aei" + consonants, "aeio" + consonants, "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起五十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let consonants = "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"
        let hyphenatedUppercase = consonants.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: [hyphenatedUppercase, consonants.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlyFiftySixConsecutiveConsonants() {
        let consonants = "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"
        XCTAssertEqual(consonants.count, 56)
        let result = WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: [String(consonants.dropLast()), consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let consonants = "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgb"
        let result = WordbookEnglishFirstSexquinquagintupleConsonantPositionDistribution(words: [consonants, "aeio" + consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
