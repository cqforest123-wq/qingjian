//! 生词本英文单词首个七十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run75: String { String(repeating: "bcdfg", count: 15) }
    private var run74: String { String(repeating: "bcdfg", count: 14) + "bcdf" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run75.count, 75)
        XCTAssertEqual(run74.count, 74)
        let words = [run75, "a" + run75, "ae" + run75, "aei" + run75, "aeio" + run75, "aeiou" + run75, run74, "aeiou", "123", ""]
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十五连辅音", "第 2 位起七十五连辅音", "第 3 位起七十五连辅音",
            "第 4 位起七十五连辅音", "第 5 位+起七十五连辅音", "无七十五连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyFiveConsecutiveConsonants() {
        let exact = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run75])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run74])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run74 + "a" + run74])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run75 + "aeiou" + run75])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十五连辅音")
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
            let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [prefix + run75])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run75.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run74PlusY = run74 + "y"
        XCTAssertEqual(run74PlusY.count, 75)
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run74PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十五连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstQuinquaseptuagintupleConsonantPositionDistribution(words: [run75, "a" + run75])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
