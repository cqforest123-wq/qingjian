//! 生词本英文单词首个六十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let vowels = String(repeating: "aeiou", count: 12)
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: [vowels, "b" + vowels, "bc" + vowels, "bcd" + vowels, "bcdf" + vowels, "bcdfg" + vowels, String(vowels.dropLast()), "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let vowels = String(repeating: "aeiou", count: 12)
        let separated = vowels.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: [separated, vowels.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyVowelsMatchesAndFiftyNineDoesNot() {
        let sixty = String(repeating: "aeiou", count: 12)
        let fiftyNine = String(sixty.dropLast())
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: [sixty, fiftyNine])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let vowels = String(repeating: "aeiou", count: 12)
        let result = WordbookEnglishFirstSexagintupleVowelPositionDistribution(words: ["bcdfg" + vowels, vowels])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
