//! 生词本英文单词末个六十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemsexagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run69 = String(repeating: "bcdfg", count: 13) + "bcdf"
    private let run68 = String(repeating: "bcdfg", count: 13) + "bcd"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [
            run69, run69 + "a", run69 + "ae", run69 + "aei", run69 + "aeio", run69 + "aeiou", run68, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 73 位+起六十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [run69, run69 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyEightConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [run68])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [run69 + "aeiou" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: [
            run69, run69 + "a", run69 + "ae", run69 + "aei", run69 + "aeio", run69 + "aeiou"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastNovemsexagintupleConsonantPositionDistribution(words: ["y" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
