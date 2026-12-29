//! 生词本英文单词末个六十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run65 = String(repeating: "aeiou", count: 13)
    private let run64 = String(repeating: "aeiou", count: 12) + "aeio"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [
            run65, run65 + "b", run65 + "bc", run65 + "bcd", run65 + "bcdf", run65 + "bcdfg", run64, "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 69 位+起六十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyFiveConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [run65, run65 + "bcdfg"])
        XCTAssertEqual(run65.count, 65)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyFourConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [run64])
        XCTAssertEqual(run64.count, 64)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [run65 + "b" + run65])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastQuinsexagintupleVowelPositionDistribution(words: [
            run65.uppercased(), run65 + "b", run65 + "bc", run65 + "bcd", run65 + "bcdf", run65 + "bcdfg",
            run65.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
