//! 生词本英文单词末个七十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run75 = String(repeating: "bcdfg", count: 15)
    private let run74 = String(repeating: "bcdfg", count: 14) + "bcdf"

    func testHandCalculatedSample() {
        XCTAssertEqual(run75.count, 75)
        XCTAssertEqual(run74.count, 74)
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [
            run75, run75 + "a", run75 + "ae", run75 + "aei", run75 + "aeio", run75 + "aeiou", run74, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 75 位起七十五连辅音", "倒数第 76 位起七十五连辅音", "倒数第 77 位起七十五连辅音",
            "倒数第 78 位起七十五连辅音", "倒数第 79 位+起七十五连辅音", "无七十五连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 79 位+起七十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run75, run75 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyFourConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [run74])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [run74 + "a" + run74])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [
            run75 + "aeiou" + run75, "b" + run75
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 75 位起七十五连辅音"),
            ("a", "倒数第 76 位起七十五连辅音"),
            ("ae", "倒数第 77 位起七十五连辅音"),
            ("aei", "倒数第 78 位起七十五连辅音"),
            ("aeio", "倒数第 79 位+起七十五连辅音"),
            ("aeiou", "倒数第 79 位+起七十五连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [run75 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run75.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: ["u" + run74])
        let withV = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: ["v" + run74])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run74).count, 75)
        let result = WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution(words: ["y" + run74])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 75 位起七十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
