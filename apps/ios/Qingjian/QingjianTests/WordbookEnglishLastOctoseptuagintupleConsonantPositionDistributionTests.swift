//! 生词本英文单词末个七十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctoseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run77 = String(repeating: "bcdfg", count: 15) + "bc"
    private let run78 = String(repeating: "bcdfg", count: 15) + "bcd"

    func testHandCalculatedSample() {
        XCTAssertEqual(run78.count, 78)
        XCTAssertEqual(run77.count, 77)
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [
            run78, run78 + "a", run78 + "ae", run78 + "aei", run78 + "aeio", run78 + "aeiou",
            run77, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 78 位起七十八连辅音", "倒数第 79 位起七十八连辅音", "倒数第 80 位起七十八连辅音",
            "倒数第 81 位起七十八连辅音", "倒数第 82 位+起七十八连辅音", "无七十八连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 82 位+起七十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run78, run78 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventySevenConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [run77])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [run77 + "a" + run77])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [
            run78 + "aeiou" + run78, "b" + run78
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 78 位起七十八连辅音"),
            ("a", "倒数第 79 位起七十八连辅音"),
            ("ae", "倒数第 80 位起七十八连辅音"),
            ("aei", "倒数第 81 位起七十八连辅音"),
            ("aeio", "倒数第 82 位+起七十八连辅音"),
            ("aeiou", "倒数第 82 位+起七十八连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [run78 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run78.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: ["u" + run77])
        let withV = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: ["v" + run77])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run77).count, 78)
        let result = WordbookEnglishLastOctoseptuagintupleConsonantPositionDistribution(words: ["y" + run77])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 78 位起七十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
