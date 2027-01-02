//! 生词本英文单词末个八十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctogintupleConsonantPositionDistributionTests: XCTestCase {
    private let run79 = String(repeating: "bcdfg", count: 15) + "bcdf"
    private let run80 = String(repeating: "bcdfg", count: 16)

    func testHandCalculatedSample() {
        XCTAssertEqual(run80.count, 80)
        XCTAssertEqual(run79.count, 79)
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [
            run80, run80 + "a", run80 + "ae", run80 + "aei", run80 + "aeio", run80 + "aeiou",
            run79, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 80 位起八十连辅音", "倒数第 81 位起八十连辅音", "倒数第 82 位起八十连辅音",
            "倒数第 83 位起八十连辅音", "倒数第 84 位+起八十连辅音", "无八十连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 84 位+起八十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: ["aeiou" + run80, run80 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyNineConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [run79])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无八十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [run79 + "a" + run79])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [
            run80 + "aeiou" + run80, "b" + run80
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 80 位起八十连辅音"),
            ("a", "倒数第 81 位起八十连辅音"),
            ("ae", "倒数第 82 位起八十连辅音"),
            ("aei", "倒数第 83 位起八十连辅音"),
            ("aeio", "倒数第 84 位+起八十连辅音"),
            ("aeiou", "倒数第 84 位+起八十连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [run80 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run80.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: ["u" + run79])
        let withV = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: ["v" + run79])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run79).count, 80)
        let result = WordbookEnglishLastOctogintupleConsonantPositionDistribution(words: ["y" + run79])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 80 位起八十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
