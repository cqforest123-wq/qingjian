//! 生词本英文单词首个六十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run65 = String(repeating: "aeiou", count: 13)
    private let run64 = String(repeating: "aeiou", count: 12) + "aeio"

    func testHandCalculatedSample() {
        XCTAssertEqual(run65.count, 65)
        XCTAssertEqual(run64.count, 64)
        let words = [run65, "b" + run65, "bc" + run65, "bcd" + run65, "bcdf" + run65, "bcdfg" + run65, run64, "123", ""]
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyFiveConsecutiveVowels() {
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: [run65, run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: [run65 + "bcdf" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run65, "b" + run65, "bc" + run65, "bcd" + run65, "bcdf" + run65, "bcdfg" + run65]
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndSeparators() {
        let separatedUppercase = run65.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: [separatedUppercase, "bcdfg", "123abc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstQuinsexagintupleVowelPositionDistribution(words: [run65, "b" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
