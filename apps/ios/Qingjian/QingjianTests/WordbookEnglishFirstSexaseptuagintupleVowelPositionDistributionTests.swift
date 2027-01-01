//! 生词本英文单词首个七十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexaseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run76: String { run75 + "a" }
    private var run75: String { String(repeating: "aeiou", count: 15) }

    func testHandCalculatedSample() {
        XCTAssertEqual(run76.count, 76)
        XCTAssertEqual(run75.count, 75)
        let words = [
            run76, "b" + run76, "bc" + run76, "bcd" + run76, "bcdf" + run76,
            "bcdfg" + run76, run75, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventySixConsecutiveVowels() {
        let exact = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: [run76])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: [run75])
        XCTAssertEqual(short.peakLabel, "无七十六连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run76 + "bcdfg" + run76, "bc" + run76 + "a"]
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起七十六连元音"), ("b", "第 2 位起七十六连元音"),
            ("bc", "第 3 位起七十六连元音"), ("bcd", "第 4 位起七十六连元音"),
            ("bcdf", "第 5 位+起七十六连元音"), ("bcdfg", "第 5 位+起七十六连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: [prefix + run76])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run76.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run75 + "y" + "a"
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(
            words: [separatedUppercase, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSexaseptuagintupleVowelPositionDistribution(words: [run76, "b" + run76])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
