//! 生词本英文单词首个八十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuoctogintupleConsonantPositionDistributionTests: XCTestCase {
    private var run81: String { String(repeating: "bcdfg", count: 16) + "b" }
    private var run82: String { String(repeating: "bcdfg", count: 16) + "bc" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run82.count, 82)
        XCTAssertEqual(run81.count, 81)
        let words = [
            run82, "a" + run82, "ae" + run82, "aei" + run82, "aeio" + run82, "aeiou" + run82,
            run81, "aeiou", "123", ""
        ]
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起八十二连辅音", "第 2 位起八十二连辅音", "第 3 位起八十二连辅音",
            "第 4 位起八十二连辅音", "第 5 位+起八十二连辅音", "无八十二连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起八十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresEightyTwoConsecutiveConsonants() {
        let exact = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run82])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run81])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let words = ["a", "e", "i", "o", "u", "A", "E", "I", "O", "U"].map { run81 + $0 + run81 }
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 10])
        XCTAssertTrue(result.reconciles)
    }

    func testOverlappingWindowsStartAtFirstLetter() {
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run81 + "vv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run82 + "aeiou" + run82])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十二连辅音")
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
            let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [prefix + run82])
            XCTAssertEqual(result.rows.map(\.count), expected, "前缀为「\(prefix)」")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run82.uppercased().map(String.init).joined(separator: "-9中")
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run81PlusY = run81 + "y"
        XCTAssertEqual(run81PlusY.count, 82)
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run81PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十二连辅音")
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstDuoctogintupleConsonantPositionDistribution(words: [run82, "a" + run82])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起八十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
