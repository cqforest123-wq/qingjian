//! 生词本英文单词首个六十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemsexagintupleVowelPositionDistributionTests: XCTestCase {
    private var run69: String { String(repeating: "aeiou", count: 13) + "aeio" }
    private var run68: String { String(repeating: "aeiou", count: 13) + "aei" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run69.count, 69)
        XCTAssertEqual(run68.count, 68)
        let words = [run69, "b" + run69, "bc" + run69, "bcd" + run69, "bcdf" + run69, "bcdfg" + run69, run68, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSixtyNineConsecutiveVowels() {
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: [run69, run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: [run69 + "bcdfg" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run69, "b" + run69, "bc" + run69, "bcd" + run69, "bcdf" + run69, "bcdfg" + run69]
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run69.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: [separatedUppercase, run68 + "y", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstNovemsexagintupleVowelPositionDistribution(words: [run69, "b" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
