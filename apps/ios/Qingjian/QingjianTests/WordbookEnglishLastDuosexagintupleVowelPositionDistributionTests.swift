//! 生词本英文单词末个六十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuosexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run62 = String(repeating: "aeiou", count: 12) + "ae"
    private let run61 = String(repeating: "aeiou", count: 12) + "a"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [
            run62, run62 + "b", run62 + "bc", run62 + "bcd", run62 + "bcdf", run62 + "bcdfg", run61, "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 66 位+起六十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyTwoConsecutiveVowelsAtWordEndAndStart() {
        let prefix = "bcdfg"
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [run62, run62 + prefix])
        XCTAssertEqual(run62.count, 62)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyOneConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [run61])
        XCTAssertEqual(run61.count, 61)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [run62 + "bcdfg" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastDuosexagintupleVowelPositionDistribution(words: [
            run62.uppercased(), run62 + "b", run62 + "bc", run62 + "bcd", run62 + "bcdf", run62 + "bcdfg",
            run62.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
