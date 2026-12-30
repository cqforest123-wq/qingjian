//! 生词本英文单词末个六十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptensexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run67 = String(repeating: "aeiou", count: 13) + "ae"
    private let run66 = String(repeating: "aeiou", count: 13) + "a"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [
            run67, run67 + "b", run67 + "bc", run67 + "bcd", run67 + "bcdf", run67 + "bcdfg", run66, "bcdfg", "123", ""
        ])
        XCTAssertEqual(run67.count, 67)
        XCTAssertEqual(run66.count, 66)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 71 位+起六十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtySevenConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [run67, run67 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtySixConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [run66])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [run67 + "b" + run67])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastSeptensexagintupleVowelPositionDistribution(words: [
            run67.uppercased(), run67 + "b", run67 + "bc", run67 + "bcd", run67 + "bcdf", run67 + "bcdfg",
            run67.uppercased().map { String($0) }.joined(separator: "-_") + "y", "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
