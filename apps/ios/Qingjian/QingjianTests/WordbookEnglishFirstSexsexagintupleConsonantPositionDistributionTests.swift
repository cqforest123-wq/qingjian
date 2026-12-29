//! 生词本英文单词首个六十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexsexagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run65: String { String(repeating: "bcdfg", count: 13) }
    private var run66: String { run65 + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run65.count, 65)
        XCTAssertEqual(run66.count, 66)
        let words = [run66, "a" + run66, "ae" + run66, "aei" + run66, "aeio" + run66, "aeiou" + run66, run65, "aeiou", "123", ""]
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtySixConsecutiveConsonants() {
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: [run66, run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: [run66 + "aeiou" + run66])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run66, "a" + run66, "ae" + run66, "aei" + run66, "aeio" + run66, "aeiou" + run66]
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run66.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: [separatedUppercase, run65 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSexsexagintupleConsonantPositionDistribution(words: [run66, "a" + run66])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
