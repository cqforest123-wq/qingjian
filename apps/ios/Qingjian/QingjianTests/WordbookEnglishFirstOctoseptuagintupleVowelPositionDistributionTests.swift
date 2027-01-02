//! 生词本英文单词首个七十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctoseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run78: String { String(repeating: "aeiou", count: 15) + "aei" }
    private var run77: String { String(repeating: "aeiou", count: 15) + "ae" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run78.count, 78)
        XCTAssertEqual(run77.count, 77)
        let words = [
            run78, "b" + run78, "bc" + run78, "bcd" + run78, "bcdf" + run78,
            "bcdfg" + run78, run77, "bcdfg", "123", ""
        ]
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyEightConsecutiveVowels() {
        let exact = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: [run78])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: [run77])
        XCTAssertEqual(short.peakLabel, "无七十八连元音")
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let words = [run78 + "bcdfg" + run78, "bc" + run78 + "a"]
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", "第 1 位起七十八连元音"), ("b", "第 2 位起七十八连元音"),
            ("bc", "第 3 位起七十八连元音"), ("bcd", "第 4 位起七十八连元音"),
            ("bcdf", "第 5 位+起七十八连元音"), ("bcdfg", "第 5 位+起七十八连元音")
        ]
        for (prefix, label) in cases {
            let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: [prefix + run78])
            XCTAssertEqual(result.peakLabel, label, "前缀 \(prefix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run78.uppercased().map(String.init).joined(separator: "-")
        let interrupted = run77 + "y" + "a"
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(
            words: [separatedUppercase, interrupted, "bcdfg"]
        )
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstOctoseptuagintupleVowelPositionDistribution(words: [run78, "b" + run78])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
