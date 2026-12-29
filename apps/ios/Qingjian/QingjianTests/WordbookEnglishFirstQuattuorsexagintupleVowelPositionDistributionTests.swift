//! 生词本英文单词首个六十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run64 = String(repeating: "aeiou", count: 12) + "aeio"
    private let run63 = String(repeating: "aeiou", count: 12) + "aei"

    func testHandCalculatedSample() {
        let words = [run64, "b" + run64, "bc" + run64, "bcd" + run64, "bcdf" + run64, "bcdfg" + run64, run63, "123", ""]
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWordsHaveNoBuckets() {
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: ["123", "—", ""])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyFourVowelsMatchesAndSixtyThreeDoesNot() {
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: [run64, run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFirstOfMultipleWindowsDeterminesBucket() {
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: ["b" + run64 + "c" + run64])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEachStartingPositionUsesItsBucket() {
        let words = [run64, "b" + run64, "bc" + run64, "bcd" + run64, "bcdf" + run64, "bcdfg" + run64, run63]
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: words)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run64.map(String.init).joined(separator: "-").uppercased()
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: [separated, run64.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstQuattuorsexagintupleVowelPositionDistribution(words: [run64, "b" + run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
