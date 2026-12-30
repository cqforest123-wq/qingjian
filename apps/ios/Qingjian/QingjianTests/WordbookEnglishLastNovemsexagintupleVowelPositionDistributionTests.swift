//! 生词本英文单词末个六十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run69 = String(repeating: "aeiou", count: 13) + "aeio"
    private let run68 = String(repeating: "aeiou", count: 13) + "aei"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [
            run69, run69 + "b", run69 + "bc", run69 + "bcd", run69 + "bcdf", run69 + "bcdfg", run68, "bcdfg", "123", ""
        ])
        XCTAssertEqual(run69.count, 69)
        XCTAssertEqual(run68.count, 68)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 73 位+起六十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyNineConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [run69, run69 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyEightConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [run68])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [run69 + "bc" + run69])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastNovemsexagintupleVowelPositionDistribution(words: [
            run69.uppercased(), run69 + "b", run69 + "bc", run69 + "bcd", run69 + "bcdf", run69 + "bcdfg",
            run69.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
