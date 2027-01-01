//! 生词本英文单词首个七十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run75: String { String(repeating: "bcdfg", count: 15) }
    private var run76: String { run75 + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run76.count, 76)
        XCTAssertEqual(run75.count, 75)
        let words = [run76, "a" + run76, "ae" + run76, "aei" + run76, "aeio" + run76, "aeiou" + run76, run75, "aeiou", "123", ""]
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十六连辅音", "第 2 位起七十六连辅音", "第 3 位起七十六连辅音",
            "第 4 位起七十六连辅音", "第 5 位+起七十六连辅音", "无七十六连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventySixConsecutiveConsonants() {
        let exact = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run76])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run75])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run75 + "a" + run75])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run76 + "aeiou" + run76])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十六连辅音")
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
            let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [prefix + run76])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run76.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run75PlusY = run75 + "y"
        XCTAssertEqual(run75PlusY.count, 76)
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run75PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十六连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstSexaseptuagintupleConsonantPositionDistribution(words: [run76, "a" + run76])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
