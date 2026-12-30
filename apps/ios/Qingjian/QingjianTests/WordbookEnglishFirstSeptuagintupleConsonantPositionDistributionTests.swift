//! 生词本英文单词首个七十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run70: String { String(repeating: "bcdfg", count: 14) }
    private var run69: String { String(repeating: "bcdfg", count: 13) + "bcdf" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run70.count, 70)
        XCTAssertEqual(run69.count, 69)
        let words = [run70, "a" + run70, "ae" + run70, "aei" + run70, "aeio" + run70, "aeiou" + run70, run69, "aeiou", "123", ""]
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySeventyConsecutiveConsonants() {
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: [run70, run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: [run70 + "aeiou" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run70, "a" + run70, "ae" + run70, "aei" + run70, "aeio" + run70, "aeiou" + run70]
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run70.uppercased().map(String.init).joined(separator: "-")
        let run69PlusY = run69 + "y"
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: [separatedUppercase, run69PlusY, "aeiou"])
        XCTAssertEqual(run69PlusY.count, 70)
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptuagintupleConsonantPositionDistribution(words: [run70, "a" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
