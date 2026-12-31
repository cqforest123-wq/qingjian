//! 生词本英文单词首个七十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run71: String { String(repeating: "bcdfg", count: 14) + "b" }
    private var run70: String { String(repeating: "bcdfg", count: 14) }

    func testHandCalculatedSample() {
        XCTAssertEqual(run71.count, 71)
        XCTAssertEqual(run70.count, 70)
        let words = [run71, "a" + run71, "ae" + run71, "aei" + run71, "aeio" + run71, "aeiou" + run71, run70, "aeiou", "123", ""]
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySeventyOneConsecutiveConsonants() {
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: [run71, run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: [run71 + "aeiou" + run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run71, "a" + run71, "ae" + run71, "aei" + run71, "aeio" + run71, "aeiou" + run71]
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run71.uppercased().map(String.init).joined(separator: "-")
        let run70PlusY = run70 + "y"
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, run70PlusY, "aeiou"])
        XCTAssertEqual(run70PlusY.count, 71)
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstUnseptuagintupleConsonantPositionDistribution(words: [run71, "a" + run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
