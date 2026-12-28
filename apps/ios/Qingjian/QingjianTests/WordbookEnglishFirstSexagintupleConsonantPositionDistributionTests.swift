//! 生词本英文单词首个六十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let consonants = String(repeating: "bcdfg", count: 12)
        XCTAssertEqual(consonants.count, 60)
        let result = WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: [consonants, "a" + consonants, "ae" + consonants, "aei" + consonants, "aeio" + consonants, "aeiou" + consonants, "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let consonants = String(repeating: "bcdfg", count: 12)
        let hyphenatedUppercase = consonants.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: [hyphenatedUppercase, consonants.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyConsecutiveConsonants() {
        let consonants = String(repeating: "bcdfg", count: 12)
        XCTAssertEqual(consonants.count, 60)
        let result = WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: [String(consonants.dropLast()), consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let consonants = String(repeating: "bcdfg", count: 12)
        let result = WordbookEnglishFirstSexagintupleConsonantPositionDistribution(words: [consonants, "aeiou" + consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
