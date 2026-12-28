//! 生词本英文单词首个六十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuosexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let run61 = String(repeating: "bcdfg", count: 12) + "b"
        XCTAssertEqual(run62.count, 62)
        XCTAssertEqual(run61.count, 61)
        let words = [run62, "a" + run62, "ae" + run62, "aei" + run62, "aeio" + run62, "aeiou" + run62, run61, "aeiou", "123", ""]
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyTwoConsecutiveConsonants() {
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let run61 = String(repeating: "bcdfg", count: 12) + "b"
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: [run62, run61])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: [run62 + "aeiou" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let run61 = String(repeating: "bcdfg", count: 12) + "b"
        let separatedUppercase = run62.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: [separatedUppercase, run61 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let result = WordbookEnglishFirstDuosexagintupleConsonantPositionDistribution(words: [run62, "a" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
