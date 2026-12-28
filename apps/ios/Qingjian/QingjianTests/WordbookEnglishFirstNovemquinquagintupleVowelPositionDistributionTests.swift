//! 生词本英文单词首个五十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemquinquagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let vowels = String(repeating: "aeiou", count: 11) + "aeio"
        let result = WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: [vowels, "b" + vowels, "bc" + vowels, "bcd" + vowels, "bcdf" + vowels, "bcdfg" + vowels, "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起五十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let vowels = String(repeating: "aeiou", count: 11) + "aeio"
        let separated = vowels.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: [separated, vowels.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactly59VowelsMatchesAnd58DoesNot() {
        let fiftyNine = String(repeating: "aeiou", count: 11) + "aeio"
        let fiftyEight = String(repeating: "aeiou", count: 11) + "aei"
        let result = WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: [fiftyNine, fiftyEight])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let vowels = String(repeating: "aeiou", count: 11) + "aeio"
        let result = WordbookEnglishFirstNovemquinquagintupleVowelPositionDistribution(words: ["bcdfg" + vowels, vowels])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
