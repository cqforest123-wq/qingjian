//! 生词本英文单词首个六十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinsexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        XCTAssertEqual(run65.count, 65)
        XCTAssertEqual(run64.count, 64)
        let words = [run65, "a" + run65, "ae" + run65, "aei" + run65, "aeio" + run65, "aeiou" + run65, run64, "aeiou", "123", ""]
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyFiveConsecutiveConsonants() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: [run65, run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: [run65 + "aeiou" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let words = [run65, "a" + run65, "ae" + run65, "aei" + run65, "aeio" + run65, "aeiou" + run65]
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let separatedUppercase = run65.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: [separatedUppercase, run64 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run65 = String(repeating: "bcdfg", count: 13)
        let result = WordbookEnglishFirstQuinsexagintupleConsonantPositionDistribution(words: [run65, "a" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
