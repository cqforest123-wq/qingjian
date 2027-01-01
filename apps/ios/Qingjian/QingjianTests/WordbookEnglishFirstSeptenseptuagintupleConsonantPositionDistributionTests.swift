//! 生词本英文单词首个七十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run76: String { String(repeating: "bcdfg", count: 15) + "b" }
    private var run77: String { String(repeating: "bcdfg", count: 15) + "bc" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run77.count, 77)
        XCTAssertEqual(run76.count, 76)
        let words = [
            run77, "a" + run77, "ae" + run77, "aei" + run77, "aeio" + run77, "aeiou" + run77,
            run76, "aeiou", "123", ""
        ]
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十七连辅音", "第 2 位起七十七连辅音", "第 3 位起七十七连辅音",
            "第 4 位起七十七连辅音", "第 5 位+起七十七连辅音", "无七十七连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventySevenConsecutiveConsonants() {
        let exact = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run77])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run76])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let words = ["a", "e", "i", "o", "u"].map { run76 + $0 + run76 }
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 5])
        XCTAssertTrue(result.reconciles)
    }

    func testOverlappingWindowsStartAtFirstLetter() {
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run76 + "vv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run77 + "aeiou" + run77])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let cases = [
            ("", [1, 0, 0, 0, 0, 0]),
            ("a", [0, 1, 0, 0, 0, 0]),
            ("ae", [0, 0, 1, 0, 0, 0]),
            ("aei", [0, 0, 0, 1, 0, 0]),
            ("aeio", [0, 0, 0, 0, 1, 0]),
            ("aeiou", [0, 0, 0, 0, 1, 0])
        ]
        for (prefix, expected) in cases {
            let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [prefix + run77])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run77.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run76PlusY = run76 + "y"
        XCTAssertEqual(run76PlusY.count, 77)
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run76PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十七连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution(words: [run77, "a" + run77])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
