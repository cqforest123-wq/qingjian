//! 生词本英文单词首个七十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run75: String { String(repeating: "aeiou", count: 15) }
    private var run74: String { String(repeating: "aeiou", count: 14) + "aeio" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run75.count, 75)
        XCTAssertEqual(run74.count, 74)
        let words = [
            run75, "b" + run75, "bc" + run75, "bcd" + run75, "bcdf" + run75,
            "bcdfg" + run75, run74, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyFiveConsecutiveVowels() {
        let exact = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [run75])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [run74])
        XCTAssertEqual(short.peakLabel, "无七十五连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run75 + "bcdfg" + run75, "bc" + run75 + "a"]
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起七十五连元音"), ("b", "第 2 位起七十五连元音"),
            ("bc", "第 3 位起七十五连元音"), ("bcd", "第 4 位起七十五连元音"),
            ("bcdf", "第 5 位+起七十五连元音"), ("bcdfg", "第 5 位+起七十五连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [prefix + run75])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run75.uppercased().map(String.init).joined(separator: "-")
        let interrupted = String(repeating: "aeiou", count: 7) + "y" + String(repeating: "aeiou", count: 8)
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [separatedUppercase, interrupted, "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleVowelPositionDistribution(words: [run75, "b" + run75])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
