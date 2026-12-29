//! 生词本英文单词首个六十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        XCTAssertEqual(run64.count, 64)
        XCTAssertEqual(run63.count, 63)
        let words = [run64, "a" + run64, "ae" + run64, "aei" + run64, "aeio" + run64, "aeiou" + run64, run63, "aeiou", "123", ""]
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyFourConsecutiveConsonants() {
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: [run64, run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: [run64 + "aeiou" + run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let separatedUppercase = run64.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: [separatedUppercase, run63 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"
        let result = WordbookEnglishFirstQuattuorsexagintupleConsonantPositionDistribution(words: [run64, "a" + run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
