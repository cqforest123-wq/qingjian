//! 生词本英文单词首个七十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run72: String { String(repeating: "bcdfg", count: 14) + "bc" }
    private var run71: String { String(repeating: "bcdfg", count: 14) + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run72.count, 72)
        XCTAssertEqual(run71.count, 71)
        let words = [run72, "a" + run72, "ae" + run72, "aei" + run72, "aeio" + run72, "aeiou" + run72, run71, "aeiou", "123", ""]
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyTwoConsecutiveConsonants() {
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [run72, run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [run72 + "aeiou" + run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run72, "a" + run72, "ae" + run72, "aei" + run72, "aeio" + run72, "aeiou" + run72]
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run72.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run71PlusY = run71 + "y"
        XCTAssertEqual(run71PlusY.count, 72)
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [run71PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十二连辅音")
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstDuoseptuagintupleConsonantPositionDistribution(words: [run72, "a" + run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
