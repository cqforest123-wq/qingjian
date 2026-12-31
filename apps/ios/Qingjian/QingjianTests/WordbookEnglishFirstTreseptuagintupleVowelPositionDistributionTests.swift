//! 生词本英文单词首个七十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTreseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private var run73: String { String(repeating: "aeiou", count: 14) + "aei" }
    private var run72: String { String(repeating: "aeiou", count: 14) + "ae" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run73.count, 73)
        XCTAssertEqual(run72.count, 72)
        let words = [run73, "b" + run73, "bc" + run73, "bcd" + run73, "bcdf" + run73, "bcdfg" + run73, run72, "bcdfg", "123", ""]
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyThreeConsecutiveVowels() {
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: [run73, run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: [run73 + "bcdfg" + run73])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run73, "b" + run73, "bc" + run73, "bcd" + run73, "bcdf" + run73, "bcdfg" + run73]
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndTreatsYAsConsonant() {
        let separatedUppercase = run73.uppercased().map(String.init).joined(separator: "-")
        let interrupted = String(repeating: "aeiou", count: 7) + "y" + String(repeating: "aeiou", count: 8)
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: [separatedUppercase, interrupted, "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstTreseptuagintupleVowelPositionDistribution(words: [run73, "b" + run73])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
