//! 生词本英文单词首个六十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTresexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run63 = String(repeating: "aeiou", count: 12) + "aei"

    func testHandCalculatedSample() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let words = [run63, "b" + run63, "bc" + run63, "bcd" + run63, "bcdf" + run63, "bcdfg" + run63, run62, "123", ""]
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyThreeVowelsMatchesAndSixtyTwoDoesNot() {
        let run62 = String(repeating: "aeiou", count: 12) + "ae"
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: [run63, run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFirstOfMultipleWindowsDeterminesBucket() {
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: ["b" + run63 + "c" + run63])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run63.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: [separated, run63.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstTresexagintupleVowelPositionDistribution(words: [run63, "b" + run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
