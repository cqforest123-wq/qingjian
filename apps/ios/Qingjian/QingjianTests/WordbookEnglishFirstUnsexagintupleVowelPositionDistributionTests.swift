//! 生词本英文单词首个六十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnsexagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let run61 = String(repeating: "aeiou", count: 12) + "a"
        let run60 = String(run61.dropLast())
        let words = [run61, "b" + run61, "bc" + run61, "bcd" + run61, "bcdf" + run61, "bcdfg" + run61, run60, "123", ""]
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyOneVowelsMatchesAndSixtyDoesNot() {
        let run61 = String(repeating: "aeiou", count: 12) + "a"
        let run60 = String(run61.dropLast())
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: [run61, run60])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFirstOfMultipleWindowsDeterminesBucket() {
        let run61 = String(repeating: "aeiou", count: 12) + "a"
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: ["b" + run61 + "c" + run61])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let run61 = String(repeating: "aeiou", count: 12) + "a"
        let separated = run61.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: [separated, run61.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let run61 = String(repeating: "aeiou", count: 12) + "a"
        let result = WordbookEnglishFirstUnsexagintupleVowelPositionDistribution(words: [run61, "b" + run61])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十一连元音")
        XCTAssertTrue(result.reconciles)
    }
}
