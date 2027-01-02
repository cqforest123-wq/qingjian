//! 生词本英文单词末个八十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnoctogintupleVowelPositionDistributionTests: XCTestCase {
    private let run81 = String(repeating: "aeiou", count: 16) + "a"
    private let run80 = String(repeating: "aeiou", count: 16)

    func testHandCalculatedSample() {
        XCTAssertEqual(run81.count, 81)
        XCTAssertEqual(run80.count, 80)
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [
            run81, run81 + "b", run81 + "bc", run81 + "bcd", run81 + "bcdf", run81 + "bcdfg",
            run80, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 85 位+起八十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: ["bcdfg" + run81, run81 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 81 位起八十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEightyVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [run80])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无八十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [
            run81 + "bcdfg" + run81 + "bc", run81 + run81 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 81 位起八十一连元音"),
            ("b", "倒数第 82 位起八十一连元音"),
            ("bc", "倒数第 83 位起八十一连元音"),
            ("bcd", "倒数第 84 位起八十一连元音"),
            ("bcdf", "倒数第 85 位+起八十一连元音"),
            ("bcdfg", "倒数第 85 位+起八十一连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [run81 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(run81.prefix(35)) + "y" + String(run81.dropFirst(35))
        let separatedUppercase = run81.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastUnoctogintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
