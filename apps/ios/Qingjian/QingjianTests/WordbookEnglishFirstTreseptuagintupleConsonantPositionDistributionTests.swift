//! 生词本英文单词首个七十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTreseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private var run73: String { String(repeating: "bcdfg", count: 14) + "bcd" }
    private var run72: String { String(repeating: "bcdfg", count: 14) + "bc" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run73.count, 73)
        XCTAssertEqual(run72.count, 72)
        let words = [run73, "a" + run73, "ae" + run73, "aei" + run73, "aeio" + run73, "aeiou" + run73, run72, "aeiou", "123", ""]
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "第 5 位+起七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedSeparately() {
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresSeventyThreeConsecutiveConsonants() {
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [run73, run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testUsesFirstMatchingWindow() {
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [run73 + "aeiou" + run73])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEveryStartingPositionBoundary() {
        let words = [run73, "a" + run73, "ae" + run73, "aei" + run73, "aeio" + run73, "aeiou" + run73]
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let separatedUppercase = run73.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [separatedUppercase, "AEIOU" + separatedUppercase])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTreatsYAsConsonant() {
        let run72PlusY = run72 + "y"
        XCTAssertEqual(run72PlusY.count, 73)
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [run72PlusY])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十三连辅音")
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstTreseptuagintupleConsonantPositionDistribution(words: [run73, "a" + run73])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
