//! 生词本英文单词首个七十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run77: String { String(repeating: "bcdfg", count: 15) + "bc" }
    private var run78: String { String(repeating: "bcdfg", count: 15) + "bcd" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run78.count, 78)
        XCTAssertEqual(run77.count, 77)
        let words = [
            run78, "a" + run78, "ae" + run78, "aei" + run78, "aeio" + run78, "aeiou" + run78,
            run77, "aeiou", "123", ""
        ]
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十八连辅音", "第 2 位起七十八连辅音", "第 3 位起七十八连辅音",
            "第 4 位起七十八连辅音", "第 5 位+起七十八连辅音", "无七十八连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyEightConsecutiveConsonants() {
        let exact = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run78])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run77])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let words = ["a", "e", "i", "o", "u"].map { run77 + $0 + run77 }
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 5])
        XCTAssertTrue(result.reconciles)
    }

    func testOverlappingWindowsStartAtFirstLetter() {
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run77 + "vv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run78 + "aeiou" + run78])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十八连辅音")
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
            let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [prefix + run78])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run78.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run77PlusY = run77 + "y"
        XCTAssertEqual(run77PlusY.count, 78)
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run77PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十八连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstOctoseptuagintupleConsonantPositionDistribution(words: [run78, "a" + run78])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
