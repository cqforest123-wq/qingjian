//! 生词本英文单词首个八十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnoctogintupleConsonantPositionDistributionTests: XCTestCase {
    private var run80: String { String(repeating: "bcdfg", count: 16) }
    private var run81: String { run80 + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run81.count, 81)
        XCTAssertEqual(run80.count, 80)
        let words = [
            run81, "a" + run81, "ae" + run81, "aei" + run81, "aeio" + run81, "aeiou" + run81,
            run80, "aeiou", "123", ""
        ]
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起八十一连辅音", "第 2 位起八十一连辅音", "第 3 位起八十一连辅音",
            "第 4 位起八十一连辅音", "第 5 位+起八十一连辅音", "无八十一连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起八十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresEightyOneConsecutiveConsonants() {
        let exact = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run81])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run80])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let words = ["a", "e", "i", "o", "u", "A", "E", "I", "O", "U"].map { run80 + $0 + run80 }
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 10])
        XCTAssertTrue(result.reconciles)
    }

    func testOverlappingWindowsStartAtFirstLetter() {
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run80 + "vv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run81 + "aeiou" + run81])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十一连辅音")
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
            let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [prefix + run81])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run81.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run80PlusY = run80 + "y"
        XCTAssertEqual(run80PlusY.count, 81)
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run80PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十一连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstUnoctogintupleConsonantPositionDistribution(words: [run81, "a" + run81])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
