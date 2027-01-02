//! 生词本英文单词末个八十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnoctogintupleConsonantPositionDistributionTests: XCTestCase {
    private let run80 = String(repeating: "bcdfg", count: 16)
    private let run81 = String(repeating: "bcdfg", count: 16) + "b"

    func testHandCalculatedSample() {
        XCTAssertEqual(run81.count, 81)
        XCTAssertEqual(run80.count, 80)
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [
            run81, run81 + "a", run81 + "ae", run81 + "aei", run81 + "aeio", run81 + "aeiou",
            run80, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 81 位起八十一连辅音", "倒数第 82 位起八十一连辅音", "倒数第 83 位起八十一连辅音",
            "倒数第 84 位起八十一连辅音", "倒数第 85 位+起八十一连辅音", "无八十一连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 85 位+起八十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: ["aeiou" + run81, run81 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEightyConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [run80])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无八十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [run80 + "a" + run80])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [
            run81 + "aeiou" + run81, "b" + run81
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 81 位起八十一连辅音"),
            ("a", "倒数第 82 位起八十一连辅音"),
            ("ae", "倒数第 83 位起八十一连辅音"),
            ("aei", "倒数第 84 位起八十一连辅音"),
            ("aeio", "倒数第 85 位+起八十一连辅音"),
            ("aeiou", "倒数第 85 位+起八十一连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [run81 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run81.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: ["u" + run80])
        let withV = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: ["v" + run80])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run80).count, 81)
        let result = WordbookEnglishLastUnoctogintupleConsonantPositionDistribution(words: ["y" + run80])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 81 位起八十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
