//! 生词本英文单词末个八十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuoctogintupleConsonantPositionDistributionTests: XCTestCase {
    private let run81 = String(repeating: "bcdfg", count: 16) + "b"
    private let run82 = String(repeating: "bcdfg", count: 16) + "bc"

    func testHandCalculatedSample() {
        XCTAssertEqual(run82.count, 82)
        XCTAssertEqual(run81.count, 81)
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [
            run82, run82 + "a", run82 + "ae", run82 + "aei", run82 + "aeio", run82 + "aeiou",
            run81, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.label), [
            "倒数第 82 位起八十二连辅音", "倒数第 83 位起八十二连辅音", "倒数第 84 位起八十二连辅音",
            "倒数第 85 位起八十二连辅音", "倒数第 86 位+起八十二连辅音", "无八十二连辅音"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 86 位+起八十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: ["aeiou" + run82, run82 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEightyOneConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [run81])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无八十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testVowelBreaksConsonantRun() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [run81 + "a" + run81])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [
            run82 + "aeiou" + run82, "b" + run82
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 82 位起八十二连辅音"),
            ("a", "倒数第 83 位起八十二连辅音"),
            ("ae", "倒数第 84 位起八十二连辅音"),
            ("aei", "倒数第 85 位起八十二连辅音"),
            ("aeio", "倒数第 86 位+起八十二连辅音"),
            ("aeiou", "倒数第 86 位+起八十二连辅音")
        ]
        for (suffix, expectedLabel) in cases {
            let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [run82 + suffix])
            XCTAssertEqual(result.peakLabel, expectedLabel)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonEnglishCharacters() {
        let separated = run82.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: [separated + "AE中1"])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testUIsAVowelAndVIsAConsonant() {
        let withU = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: ["u" + run81])
        let withV = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: ["v" + run81])
        XCTAssertEqual(withU.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(withV.rows.map(\.count), [1, 0, 0, 0, 0, 0])
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        XCTAssertEqual(("y" + run81).count, 82)
        let result = WordbookEnglishLastDuoctogintupleConsonantPositionDistribution(words: ["y" + run81])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [100, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertEqual(result.invalidPercentage, 0)
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.peakLabel, "倒数第 82 位起八十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
