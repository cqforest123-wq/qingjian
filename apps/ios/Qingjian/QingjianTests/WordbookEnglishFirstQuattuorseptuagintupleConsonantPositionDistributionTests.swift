//! 生词本英文单词首个七十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run74: String { String(repeating: "bcdfg", count: 14) + "bcdf" }
    private var run73: String { String(repeating: "bcdfg", count: 14) + "bcd" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run74.count, 74)
        XCTAssertEqual(run73.count, 73)
        let words = [run74, "a" + run74, "ae" + run74, "aei" + run74, "aeio" + run74, "aeiou" + run74, run73, "aeiou", "123", ""]
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.label), [
            "第 1 位起七十四连辅音", "第 2 位起七十四连辅音", "第 3 位起七十四连辅音",
            "第 4 位起七十四连辅音", "第 5 位+起七十四连辅音", "无七十四连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyFourConsecutiveConsonants() {
        let exact = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run74])
        XCTAssertEqual(exact.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(exact.reconciles)

        let short = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run73])
        XCTAssertEqual(short.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(short.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run73 + "a" + run73])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run74 + "aeiou" + run74])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run74, "a" + run74, "ae" + run74, "aei" + run74, "aeio" + run74, "aeiou" + run74]
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run74.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run73PlusY = run73 + "y"
        XCTAssertEqual(run73PlusY.count, 74)
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run73PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十四连辅音")
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstQuattuorseptuagintupleConsonantPositionDistribution(words: [run74, "a" + run74])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
