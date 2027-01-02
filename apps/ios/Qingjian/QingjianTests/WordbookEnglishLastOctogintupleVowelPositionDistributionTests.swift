//! 生词本英文单词末个八十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctogintupleVowelPositionDistributionTests: XCTestCase {
    private let run80 = String(repeating: "aeiou", count: 16)
    private let run79 = String(repeating: "aeiou", count: 15) + "aeio"

    func testHandCalculatedSample() {
        XCTAssertEqual(run80.count, 80)
        XCTAssertEqual(run79.count, 79)
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [
            run80, run80 + "b", run80 + "bc", run80 + "bcd", run80 + "bcdf", run80 + "bcdfg", run79, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 84 位+起八十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: ["bcdfg" + run80, run80 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 80 位起八十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyNineVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [run79])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无八十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [
            run80 + "bcdfg" + run80 + "bc", run80 + run80 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 80 位起八十连元音"),
            ("b", "倒数第 81 位起八十连元音"),
            ("bc", "倒数第 82 位起八十连元音"),
            ("bcd", "倒数第 83 位起八十连元音"),
            ("bcdf", "倒数第 84 位+起八十连元音"),
            ("bcdfg", "倒数第 84 位+起八十连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [run80 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(run80.prefix(35)) + "y" + String(run80.dropFirst(35))
        let separatedUppercase = run80.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastOctogintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
