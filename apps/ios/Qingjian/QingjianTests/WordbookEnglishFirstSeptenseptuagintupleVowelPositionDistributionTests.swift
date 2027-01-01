//! 生词本英文单词首个七十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run77: String { String(repeating: "aeiou", count: 15) + "ae" }
    private var run76: String { String(repeating: "aeiou", count: 15) + "a" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run77.count, 77)
        XCTAssertEqual(run76.count, 76)
        let words = [
            run77, "b" + run77, "bc" + run77, "bcd" + run77, "bcdf" + run77,
            "bcdfg" + run77, run76, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventySevenConsecutiveVowels() {
        let exact = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: [run77])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: [run76])
        XCTAssertEqual(short.peakLabel, "无七十七连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run77 + "bcdfg" + run77, "bc" + run77 + "a"]
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起七十七连元音"), ("b", "第 2 位起七十七连元音"),
            ("bc", "第 3 位起七十七连元音"), ("bcd", "第 4 位起七十七连元音"),
            ("bcdf", "第 5 位+起七十七连元音"), ("bcdfg", "第 5 位+起七十七连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: [prefix + run77])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run77.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run76 + "y" + "a"
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(
            words: [separatedUppercase, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptenseptuagintupleVowelPositionDistribution(words: [run77, "b" + run77])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
