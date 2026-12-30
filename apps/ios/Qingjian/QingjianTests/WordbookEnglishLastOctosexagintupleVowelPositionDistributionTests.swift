//! 生词本英文单词末个六十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctosexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run68 = String(repeating: "aeiou", count: 13) + "aei"
    private let run67 = String(repeating: "aeiou", count: 13) + "ae"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [
            run68, run68 + "b", run68 + "bc", run68 + "bcd", run68 + "bcdf", run68 + "bcdfg", run67, "bcdfg", "123", ""
        ])
        XCTAssertEqual(run68.count, 68)
        XCTAssertEqual(run67.count, 67)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 72 位+起六十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyEightConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [run68, run68 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtySevenConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [run67])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [run68 + "bc" + run68])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastOctosexagintupleVowelPositionDistribution(words: [
            run68.uppercased(), run68 + "b", run68 + "bc", run68 + "bcd", run68 + "bcdf", run68 + "bcdfg",
            run68.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
