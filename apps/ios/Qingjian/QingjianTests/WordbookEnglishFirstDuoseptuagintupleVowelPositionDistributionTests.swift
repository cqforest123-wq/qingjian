//! 生词本英文单词首个七十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuoseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run72: String { String(repeating: "aeiou", count: 14) + "ae" }
    private var run71: String { String(repeating: "aeiou", count: 14) + "a" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run72.count, 72)
        XCTAssertEqual(run71.count, 71)
        let words = [run72, "b" + run72, "bc" + run72, "bcd" + run72, "bcdf" + run72, "bcdfg" + run72, run71, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyTwoConsecutiveVowels() {
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: [run72, run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: [run72 + "bcdfg" + run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run72, "b" + run72, "bc" + run72, "bcd" + run72, "bcdf" + run72, "bcdfg" + run72]
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run72.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: [separatedUppercase, run71 + "y" + "a", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstDuoseptuagintupleVowelPositionDistribution(words: [run72, "b" + run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
