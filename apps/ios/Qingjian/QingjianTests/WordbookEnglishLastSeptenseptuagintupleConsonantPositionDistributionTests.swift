//! 生词本英文单词末个七十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run76 = String(repeating: "bcdfg", count: 15) + "b"
    private let run77 = String(repeating: "bcdfg", count: 15) + "bc"

    func testHandCalculatedSample() {
        XCTAssertEqual(run77.count, 77)
        XCTAssertEqual(run76.count, 76)
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [
            run77, run77 + "a", run77 + "ae", run77 + "aei", run77 + "aeio", run77 + "aeiou",
            run76, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 77 位起七十七连辅音", "倒数第 78 位起七十七连辅音", "倒数第 79 位起七十七连辅音",
            "倒数第 80 位起七十七连辅音", "倒数第 81 位+起七十七连辅音", "无七十七连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 81 位+起七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run77, run77 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventySixConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [run76])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [run76 + "a" + run76])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [
            run77 + "aeiou" + run77, "b" + run77
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 77 位起七十七连辅音"),
            ("a", "倒数第 78 位起七十七连辅音"),
            ("ae", "倒数第 79 位起七十七连辅音"),
            ("aei", "倒数第 80 位起七十七连辅音"),
            ("aeio", "倒数第 81 位+起七十七连辅音"),
            ("aeiou", "倒数第 81 位+起七十七连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [run77 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run77.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: ["u" + run76])
        let withV = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: ["v" + run76])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run76).count, 77)
        let result = WordbookEnglishLastSeptenseptuagintupleConsonantPositionDistribution(words: ["y" + run76])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 77 位起七十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
