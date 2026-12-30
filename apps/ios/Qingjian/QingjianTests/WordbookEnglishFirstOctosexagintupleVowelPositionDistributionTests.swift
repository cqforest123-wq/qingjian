//! 生词本英文单词首个六十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctosexagintupleVowelPositionDistributionTests: XCTestCase {
    private var run67: String { String(repeating: "aeiou", count: 13) + "ae" }
    private var run68: String { run67 + "i" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run67.count, 67)
        XCTAssertEqual(run68.count, 68)
        let words = [run68, "b" + run68, "bc" + run68, "bcd" + run68, "bcdf" + run68, "bcdfg" + run68, run67, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSixtyEightConsecutiveVowels() {
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: [run68, run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: [run68 + "bcdfg" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run68, "b" + run68, "bc" + run68, "bcd" + run68, "bcdf" + run68, "bcdfg" + run68]
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run68.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: [separatedUppercase, run67 + "y", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstOctosexagintupleVowelPositionDistribution(words: [run68, "b" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
