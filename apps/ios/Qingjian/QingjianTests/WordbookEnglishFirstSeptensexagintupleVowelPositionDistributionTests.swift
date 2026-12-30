//! 生词本英文单词首个六十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptensexagintupleVowelPositionDistributionTests: XCTestCase {
    private var run66: String { String(repeating: "aeiou", count: 13) + "a" }
    private var run67: String { run66 + "e" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run66.count, 66)
        XCTAssertEqual(run67.count, 67)
        let words = [run67, "b" + run67, "bc" + run67, "bcd" + run67, "bcdf" + run67, "bcdfg" + run67, run66, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSixtySevenConsecutiveVowels() {
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: [run67, run66])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: [run67 + "bcdfg" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run67, "b" + run67, "bc" + run67, "bcd" + run67, "bcdf" + run67, "bcdfg" + run67]
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run67.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: [separatedUppercase, run66 + "y", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptensexagintupleVowelPositionDistribution(words: [run67, "b" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
