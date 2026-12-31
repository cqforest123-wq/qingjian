//! 生词本英文单词末个七十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run71 = String(repeating: "aeiou", count: 14) + "a"
    private let run70 = String(repeating: "aeiou", count: 14)

    func testHandCalculatedSample() {
        XCTAssertEqual(run71.count, 71)
        XCTAssertEqual(run70.count, 70)
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [
            run71, run71 + "b", run71 + "bc", run71 + "bcd", run71 + "bcdf", run71 + "bcdfg", run70, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 75 位+起七十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run71, run71 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 71 位起七十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [run70])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [
            run71 + "bcdfg" + run71 + "bc", run71 + run71 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 71 位起七十一连元音"),
            ("b", "倒数第 72 位起七十一连元音"),
            ("bc", "倒数第 73 位起七十一连元音"),
            ("bcd", "倒数第 74 位起七十一连元音"),
            ("bcdf", "倒数第 75 位+起七十一连元音"),
            ("bcdfg", "倒数第 75 位+起七十一连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [run71 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let separatedUppercase = run71.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastUnseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", run70 + "y"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
