//! 生词本英文单词末个六十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run66 = String(repeating: "aeiou", count: 13) + "a"
    private let run65 = String(repeating: "aeiou", count: 13)

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [
            run66, run66 + "b", run66 + "bc", run66 + "bcd", run66 + "bcdf", run66 + "bcdfg", run65, "bcdfg", "123", ""
        ])
        XCTAssertEqual(run66.count, 66)
        XCTAssertEqual(run65.count, 65)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 70 位+起六十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtySixConsecutiveVowelsAtWordEndAndWordStart() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [run66, run66 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyFiveConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [run65])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [run66 + "b" + run66])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testBucketBoundariesAndLetterFiltering() {
        let result = WordbookEnglishLastSexsexagintupleVowelPositionDistribution(words: [
            run66.uppercased(), run66 + "b", run66 + "bc", run66 + "bcd", run66 + "bcdf", run66 + "bcdfg",
            run66.uppercased().map { String($0) }.joined(separator: "-_"), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
