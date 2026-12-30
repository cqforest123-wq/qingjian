//! 生词本英文单词首个七十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run70: String { String(repeating: "aeiou", count: 14) }
    private var run69: String { String(repeating: "aeiou", count: 13) + "aeio" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run70.count, 70)
        XCTAssertEqual(run69.count, 69)
        let words = [run70, "b" + run70, "bc" + run70, "bcd" + run70, "bcdf" + run70, "bcdfg" + run70, run69, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyConsecutiveVowels() {
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: [run70, run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: [run70 + "bcdfg" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run70, "b" + run70, "bc" + run70, "bcd" + run70, "bcdf" + run70, "bcdfg" + run70]
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run70.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: [separatedUppercase, run69 + "y", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptuagintupleVowelPositionDistribution(words: [run70, "b" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
