//! 生词本英文单词末个六十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinsexagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run65 = String(repeating: "bcdfg", count: 13)
    private let run64 = String(repeating: "bcdfg", count: 12) + "bcdf"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [
            run65, run65 + "a", run65 + "ae", run65 + "aei", run65 + "aeio", run65 + "aeiou", run64, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 69 位+起六十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [run65, run65 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyFourConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [run64])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [run65 + "aeiou" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: [
            run65, run65 + "a", run65 + "ae", run65 + "aei", run65 + "aeio", run65 + "aeiou"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastQuinsexagintupleConsonantPositionDistribution(words: ["y" + run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
