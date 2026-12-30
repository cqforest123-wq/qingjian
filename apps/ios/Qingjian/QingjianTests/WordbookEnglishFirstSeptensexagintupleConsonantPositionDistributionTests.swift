//! 生词本英文单词首个六十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptensexagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run67: String { String(repeating: "bcdfg", count: 13) + "bc" }
    private var run66: String { String(repeating: "bcdfg", count: 13) + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run67.count, 67)
        XCTAssertEqual(run66.count, 66)
        let words = [run67, "a" + run67, "ae" + run67, "aei" + run67, "aeio" + run67, "aeiou" + run67, run66, "aeiou", "123", ""]
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtySevenConsecutiveConsonants() {
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: [run67, run66])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: [run67 + "aeiou" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run67, "a" + run67, "ae" + run67, "aei" + run67, "aeio" + run67, "aeiou" + run67]
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run67.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: [separatedUppercase, run66 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptensexagintupleConsonantPositionDistribution(words: [run67, "a" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
