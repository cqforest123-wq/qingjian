//! 生词本英文单词末个六十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTresexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run63 = String(repeating: "aeiou", count: 12) + "aei"
    private let run62 = String(repeating: "aeiou", count: 12) + "ae"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [
            run63, run63 + "b", run63 + "bc", run63 + "bcd", run63 + "bcdf", run63 + "bcdfg", run62, "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 67 位+起六十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyThreeConsecutiveVowelsAtWordEndAndStart() {
        let prefix = "bcdfg"
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [run63, run63 + prefix])
        XCTAssertEqual(run63.count, 63)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyTwoConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [run62])
        XCTAssertEqual(run62.count, 62)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [run63 + "bcdfg" + run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastTresexagintupleVowelPositionDistribution(words: [
            run63.uppercased(), run63 + "b", run63 + "bc", run63 + "bcd", run63 + "bcdf", run63 + "bcdfg",
            run63.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
