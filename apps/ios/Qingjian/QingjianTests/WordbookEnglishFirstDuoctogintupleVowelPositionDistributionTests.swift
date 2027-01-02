//! 生词本英文单词首个八十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuoctogintupleVowelPositionDistributionTests: XCTestCase {
    private var run81: String { String(repeating: "aeiou", count: 16) + "a" }
    private var run82: String { String(repeating: "aeiou", count: 16) + "ae" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run82.count, 82)
        XCTAssertEqual(run81.count, 81)
        let words = [
            run82, "b" + run82, "bc" + run82, "bcd" + run82, "bcdf" + run82,
            "bcdfg" + run82, run81, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起八十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresEightyTwoConsecutiveVowels() {
        let exact = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: [run82])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: [run81])
        XCTAssertEqual(short.peakLabel, "无八十二连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run82 + "bcdfg" + run82, "bc" + run82 + "a"]
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起八十二连元音"), ("b", "第 2 位起八十二连元音"),
            ("bc", "第 3 位起八十二连元音"), ("bcd", "第 4 位起八十二连元音"),
            ("bcdf", "第 5 位+起八十二连元音"), ("bcdfg", "第 5 位+起八十二连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: [prefix + run82])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run82.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run81 + "y" + "a"
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(
            words: [separatedUppercase, "1B-中" + run82, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstDuoctogintupleVowelPositionDistribution(words: [run82, "b" + run82])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
