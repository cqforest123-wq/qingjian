//! 生词本英文单词首个七十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run79: String { String(repeating: "aeiou", count: 15) + "aeio" }
    private var run78: String { String(repeating: "aeiou", count: 15) + "aei" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run79.count, 79)
        XCTAssertEqual(run78.count, 78)
        let words = [
            run79, "b" + run79, "bc" + run79, "bcd" + run79, "bcdf" + run79,
            "bcdfg" + run79, run78, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyNineConsecutiveVowels() {
        let exact = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: [run79])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: [run78])
        XCTAssertEqual(short.peakLabel, "无七十九连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run79 + "bcdfg" + run79, "bc" + run79 + "a"]
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起七十九连元音"), ("b", "第 2 位起七十九连元音"),
            ("bc", "第 3 位起七十九连元音"), ("bcd", "第 4 位起七十九连元音"),
            ("bcdf", "第 5 位+起七十九连元音"), ("bcdfg", "第 5 位+起七十九连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: [prefix + run79])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run79.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run78 + "y" + "a"
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(
            words: [separatedUppercase, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstNovemseptuagintupleVowelPositionDistribution(words: [run79, "b" + run79])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
