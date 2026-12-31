//! 生词本英文单词末个七十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run70 = String(repeating: "aeiou", count: 14)
    private let run69 = String(repeating: "aeiou", count: 13) + "aeio"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [
            run70, run70 + "b", run70 + "bc", run70 + "bcd", run70 + "bcdf", run70 + "bcdfg", run69, "bcdfg", "123", ""
        ])
        XCTAssertEqual(run70.count, 70)
        XCTAssertEqual(run69.count, 69)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 74 位+起七十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySeventyConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [run70, run70 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyNineConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [run69])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [run70 + "bc" + run70])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastSeptuagintupleVowelPositionDistribution(words: [
            run70.uppercased(), run70 + "b", run70 + "bc", run70 + "bcd", run70 + "bcdf", run70 + "bcdfg",
            run70.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg", run70 + "y"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 2, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
