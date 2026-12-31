//! 生词本英文单词末个七十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuoseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run72 = String(repeating: "bcdfg", count: 14) + "bc"
    private let run71 = String(repeating: "bcdfg", count: 14) + "b"

    func testHandCalculatedSample() {
        XCTAssertEqual(run72.count, 72)
        XCTAssertEqual(run71.count, 71)
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [
            run72, run72 + "a", run72 + "ae", run72 + "aei", run72 + "aeio", run72 + "aeiou", run71, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 76 位+起七十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run72, run72 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyOneConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [run71])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [
            run72 + "aeiou" + run72, "b" + run72
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [
            run72, run72 + "a", run72 + "ae", run72 + "aei", run72 + "aeio", run72 + "aeiou"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run72.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: ["u" + run71])
        let withV = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: ["v" + run71])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastDuoseptuagintupleConsonantPositionDistribution(words: ["y" + run71])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 72 位起七十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
