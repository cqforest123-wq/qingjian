//! 生词本英文单词首个六十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTresexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        XCTAssertEqual(run63.count, 63)
        XCTAssertEqual(run62.count, 62)
        let words = [run63, "a" + run63, "ae" + run63, "aei" + run63, "aeio" + run63, "aeiou" + run63, run62, "aeiou", "123", ""]
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyThreeConsecutiveConsonants() {
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: [run63, run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: [run63 + "aeiou" + run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let run62 = String(repeating: "bcdfg", count: 12) + "bc"
        let separatedUppercase = run63.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: [separatedUppercase, run62 + "y", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
        let result = WordbookEnglishFirstTresexagintupleConsonantPositionDistribution(words: [run63, "a" + run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
