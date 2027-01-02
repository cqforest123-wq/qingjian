//! 生词本英文单词末个七十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run78 = String(repeating: "bcdfg", count: 15) + "bcd"
    private let run79 = String(repeating: "bcdfg", count: 15) + "bcdf"

    func testHandCalculatedSample() {
        XCTAssertEqual(run79.count, 79)
        XCTAssertEqual(run78.count, 78)
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [
            run79, run79 + "a", run79 + "ae", run79 + "aei", run79 + "aeio", run79 + "aeiou",
            run78, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 79 位起七十九连辅音", "倒数第 80 位起七十九连辅音", "倒数第 81 位起七十九连辅音",
            "倒数第 82 位起七十九连辅音", "倒数第 83 位+起七十九连辅音", "无七十九连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 83 位+起七十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run79, run79 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyEightConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [run78])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [run78 + "a" + run78])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [
            run79 + "aeiou" + run79, "b" + run79
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 79 位起七十九连辅音"),
            ("a", "倒数第 80 位起七十九连辅音"),
            ("ae", "倒数第 81 位起七十九连辅音"),
            ("aei", "倒数第 82 位起七十九连辅音"),
            ("aeio", "倒数第 83 位+起七十九连辅音"),
            ("aeiou", "倒数第 83 位+起七十九连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [run79 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run79.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: ["u" + run78])
        let withV = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: ["v" + run78])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run78).count, 79)
        let result = WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution(words: ["y" + run78])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 79 位起七十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
