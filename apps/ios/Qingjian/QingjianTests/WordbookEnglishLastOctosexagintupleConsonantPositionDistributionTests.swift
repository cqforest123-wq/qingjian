//! 生词本英文单词末个六十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctosexagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run68 = String(repeating: "bcdfg", count: 13) + "bcd"
    private let run67 = String(repeating: "bcdfg", count: 13) + "bc"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [
            run68, run68 + "a", run68 + "ae", run68 + "aei", run68 + "aeio", run68 + "aeiou", run67, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 72 位+起六十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [run68, run68 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtySevenConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [run67])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [run68 + "aeiou" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: [
            run68, run68 + "a", run68 + "ae", run68 + "aei", run68 + "aeio", run68 + "aeiou"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastOctosexagintupleConsonantPositionDistribution(words: ["y" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
