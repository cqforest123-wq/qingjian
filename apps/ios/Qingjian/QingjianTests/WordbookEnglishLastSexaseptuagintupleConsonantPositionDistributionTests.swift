//! 生词本英文单词末个七十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexaseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run75 = String(repeating: "bcdfg", count: 15)
    private var run76: String { run75 + "b" }

    func testHandCalculatedSample() {
        XCTAssertEqual(run76.count, 76)
        XCTAssertEqual(run75.count, 75)
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [
            run76, run76 + "a", run76 + "ae", run76 + "aei", run76 + "aeio", run76 + "aeiou", run75, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 76 位起七十六连辅音", "倒数第 77 位起七十六连辅音", "倒数第 78 位起七十六连辅音",
            "倒数第 79 位起七十六连辅音", "倒数第 80 位+起七十六连辅音", "无七十六连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 80 位+起七十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run76, run76 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyFiveConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [run75])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [run75 + "a" + run75])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [
            run76 + "aeiou" + run76, "b" + run76
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 76 位起七十六连辅音"),
            ("a", "倒数第 77 位起七十六连辅音"),
            ("ae", "倒数第 78 位起七十六连辅音"),
            ("aei", "倒数第 79 位起七十六连辅音"),
            ("aeio", "倒数第 80 位+起七十六连辅音"),
            ("aeiou", "倒数第 80 位+起七十六连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [run76 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run76.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: ["u" + run75])
        let withV = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: ["v" + run75])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run75).count, 76)
        let result = WordbookEnglishLastSexaseptuagintupleConsonantPositionDistribution(words: ["y" + run75])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 76 位起七十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
