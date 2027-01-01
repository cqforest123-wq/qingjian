//! 生词本英文单词末个七十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run74 = String(repeating: "bcdfg", count: 14) + "bcdf"
    private let run73 = String(repeating: "bcdfg", count: 14) + "bcd"

    func testHandCalculatedSample() {
        XCTAssertEqual(run74.count, 74)
        XCTAssertEqual(run73.count, 73)
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [
            run74, run74 + "a", run74 + "ae", run74 + "aei", run74 + "aeio", run74 + "aeiou", run73, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 74 位起七十四连辅音", "倒数第 75 位起七十四连辅音", "倒数第 76 位起七十四连辅音",
            "倒数第 77 位起七十四连辅音", "倒数第 78 位+起七十四连辅音", "无七十四连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 78 位+起七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run74, run74 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyThreeConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [run73])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [run73 + "a" + run73])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [
            run74 + "aeiou" + run74, "b" + run74
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 74 位起七十四连辅音"),
            ("a", "倒数第 75 位起七十四连辅音"),
            ("ae", "倒数第 76 位起七十四连辅音"),
            ("aei", "倒数第 77 位起七十四连辅音"),
            ("aeio", "倒数第 78 位+起七十四连辅音"),
            ("aeiou", "倒数第 78 位+起七十四连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [run74 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run74.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: ["u" + run73])
        let withV = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: ["v" + run73])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run73).count, 74)
        let result = WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution(words: ["y" + run73])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 74 位起七十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
