//! 生词本英文单词首个七十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run78: String { String(repeating: "bcdfg", count: 15) + "bcd" }
    private var run79: String { String(repeating: "bcdfg", count: 15) + "bcdf" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run79.count, 79)
        XCTAssertEqual(run78.count, 78)
        let words = [
            run79, "a" + run79, "ae" + run79, "aei" + run79, "aeio" + run79, "aeiou" + run79,
            run78, "aeiou", "123", ""
        ]
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十九连辅音", "第 2 位起七十九连辅音", "第 3 位起七十九连辅音",
            "第 4 位起七十九连辅音", "第 5 位+起七十九连辅音", "无七十九连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyNineConsecutiveConsonants() {
        let exact = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run79])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run78])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let words = ["a", "e", "i", "o", "u"].map { run78 + $0 + run78 }
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 5])
        XCTAssertTrue(result.reconciles)
    }

    func testOverlappingWindowsStartAtFirstLetter() {
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run78 + "vv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run79 + "aeiou" + run79])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十九连辅音")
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
            let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [prefix + run79])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run79.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run78PlusY = run78 + "y"
        XCTAssertEqual(run78PlusY.count, 79)
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run78PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十九连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstNovemseptuagintupleConsonantPositionDistribution(words: [run79, "a" + run79])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
