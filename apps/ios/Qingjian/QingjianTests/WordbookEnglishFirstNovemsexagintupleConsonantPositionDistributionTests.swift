//! 生词本英文单词首个六十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemsexagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run69: String { String(repeating: "bcdfg", count: 13) + "bcdf" }
    private var run68: String { String(repeating: "bcdfg", count: 13) + "bcd" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run69.count, 69)
        XCTAssertEqual(run68.count, 68)
        let words = [run69, "a" + run69, "ae" + run69, "aei" + run69, "aeio" + run69, "aeiou" + run69, run68, "aeiou", "123", ""]
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyNineConsecutiveConsonants() {
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: [run69, run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: [run69 + "aeiou" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run69, "a" + run69, "ae" + run69, "aei" + run69, "aeio" + run69, "aeiou" + run69]
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run69.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: [separatedUppercase, run68 + "y", "aeiou"])
        XCTAssertEqual(run68.count + 1, 69)
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstNovemsexagintupleConsonantPositionDistribution(words: [run69, "a" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
