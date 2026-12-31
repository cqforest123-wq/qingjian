//! 生词本英文单词首个七十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run71: String { String(repeating: "aeiou", count: 14) + "a" }
    private var run70: String { String(repeating: "aeiou", count: 14) }

    func testHandCalculatedSample() {
        XCTAssertEqual(run71.count, 71)
        XCTAssertEqual(run70.count, 70)
        let words = [run71, "b" + run71, "bc" + run71, "bcd" + run71, "bcdf" + run71, "bcdfg" + run71, run70, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyOneConsecutiveVowels() {
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: [run71, run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: [run71 + "bcdfg" + run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run71, "b" + run71, "bc" + run71, "bcd" + run71, "bcdf" + run71, "bcdfg" + run71]
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run71.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: [separatedUppercase, run70 + "y", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstUnseptuagintupleVowelPositionDistribution(words: [run71, "b" + run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
