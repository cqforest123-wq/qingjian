//! 生词本英文单词首个六十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuosexagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let run61 = String(run62.dropLast())
        let words = [run62, "b" + run62, "bc" + run62, "bcd" + run62, "bcdf" + run62, "bcdfg" + run62, run61, "123", ""]
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyTwoVowelsMatchesAndSixtyOneDoesNot() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let run61 = String(run62.dropLast())
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: [run62, run61])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFirstOfMultipleWindowsDeterminesBucket() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: ["b" + run62 + "c" + run62])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let separated = run62.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: [separated, run62.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let result = WordbookEnglishFirstDuosexagintupleVowelPositionDistribution(words: [run62, "b" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
