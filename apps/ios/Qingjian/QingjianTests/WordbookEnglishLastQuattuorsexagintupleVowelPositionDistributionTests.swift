//! 生词本英文单词末个六十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run64 = String(repeating: "aeiou", count: 12) + "aeio"
    private let run63 = String(repeating: "aeiou", count: 12) + "aei"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [
            run64, run64 + "b", run64 + "bc", run64 + "bcd", run64 + "bcdf", run64 + "bcdfg", run63, "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 68 位+起六十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyFourConsecutiveVowelsAtWordEndAndStart() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [run64, run64 + "bcdfg"])
        XCTAssertEqual(run64.count, 64)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyThreeConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [run63])
        XCTAssertEqual(run63.count, 63)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [run64 + "b" + run64])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastQuattuorsexagintupleVowelPositionDistribution(words: [
            run64.uppercased(), run64 + "b", run64 + "bc", run64 + "bcd", run64 + "bcdf", run64 + "bcdfg",
            run64.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
