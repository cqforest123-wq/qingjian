//! 生词本英文单词末个七十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTreseptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run73 = String(repeating: "bcdfg", count: 14) + "bcd"
    private let run72 = String(repeating: "bcdfg", count: 14) + "bc"

    func testHandCalculatedSample() {
        XCTAssertEqual(run73.count, 73)
        XCTAssertEqual(run72.count, 72)
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [
            run73, run73 + "a", run73 + "ae", run73 + "aei", run73 + "aeio", run73 + "aeiou", run72, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 77 位+起七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: ["aeiou" + run73, run73 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyTwoConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [run72])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [
            run73 + "aeiou" + run73, "b" + run73
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 73 位起七十三连辅音"),
            ("a", "倒数第 74 位起七十三连辅音"),
            ("ae", "倒数第 75 位起七十三连辅音"),
            ("aei", "倒数第 76 位起七十三连辅音"),
            ("aeio", "倒数第 77 位+起七十三连辅音"),
            ("aeiou", "倒数第 77 位+起七十三连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [run73 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run73.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: ["u" + run72])
        let withV = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: ["v" + run72])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastTreseptuagintupleConsonantPositionDistribution(words: ["y" + run72])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 73 位起七十三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
