//! 生词本英文单词末个七十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptuagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run70 = String(repeating: "bcdfg", count: 14)
    private let run69 = String(repeating: "bcdfg", count: 13) + "bcdf"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [
            run70, run70 + "a", run70 + "ae", run70 + "aei", run70 + "aeio", run70 + "aeiou", run69, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 74 位+起七十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [run70, run70 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyNineConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [run69])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [run70 + "aeiou" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: [
            run70, run70 + "a", run70 + "ae", run70 + "aei", run70 + "aeio", run70 + "aeiou"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastSeptuagintupleConsonantPositionDistribution(words: ["y" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
