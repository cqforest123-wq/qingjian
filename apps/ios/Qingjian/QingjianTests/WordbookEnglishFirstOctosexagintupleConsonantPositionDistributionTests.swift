//! 生词本英文单词首个六十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctosexagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run68: String { String(repeating: "bcdfg", count: 13) + "bcd" }
    private var run67: String { String(repeating: "bcdfg", count: 13) + "bc" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run68.count, 68)
        XCTAssertEqual(run67.count, 67)
        let words = [run68, "a" + run68, "ae" + run68, "aei" + run68, "aeio" + run68, "aeiou" + run68, run67, "aeiou", "123", ""]
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyEightConsecutiveConsonants() {
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: [run68, run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: [run68 + "aeiou" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run68, "a" + run68, "ae" + run68, "aei" + run68, "aeio" + run68, "aeiou" + run68]
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run68.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: [separatedUppercase, run67 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstOctosexagintupleConsonantPositionDistribution(words: [run68, "a" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
