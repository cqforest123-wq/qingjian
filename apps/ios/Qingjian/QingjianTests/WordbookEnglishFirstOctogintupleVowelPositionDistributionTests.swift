//! 生词本英文单词首个八十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctogintupleVowelPositionDistributionTests: XCTestCase {
    private var run80: String { String(repeating: "aeiou", count: 16) }
    private var run79: String { String(repeating: "aeiou", count: 15) + "aeio" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run80.count, 80)
        XCTAssertEqual(run79.count, 79)
        let words = [
            run80, "b" + run80, "bc" + run80, "bcd" + run80, "bcdf" + run80,
            "bcdfg" + run80, run79, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起八十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresEightyConsecutiveVowels() {
        let exact = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: [run80])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: [run79])
        XCTAssertEqual(short.peakLabel, "无八十连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run80 + "bcdfg" + run80, "bc" + run80 + "a"]
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起八十连元音"), ("b", "第 2 位起八十连元音"),
            ("bc", "第 3 位起八十连元音"), ("bcd", "第 4 位起八十连元音"),
            ("bcdf", "第 5 位+起八十连元音"), ("bcdfg", "第 5 位+起八十连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: [prefix + run80])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run80.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run79 + "y" + "a"
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(
            words: [separatedUppercase, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstOctogintupleVowelPositionDistribution(words: [run80, "b" + run80])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
