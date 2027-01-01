//! 生词本英文单词末个七十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run75 = String(repeating: "aeiou", count: 15)
    private let run74 = String(repeating: "aeiou", count: 14) + "aeio"

    func testHandCalculatedSample() {
        XCTAssertEqual(run75.count, 75)
        XCTAssertEqual(run74.count, 74)
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [
            run75, run75 + "b", run75 + "bc", run75 + "bcd", run75 + "bcdf", run75 + "bcdfg", run74, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 79 位+起七十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run75, run75 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 75 位起七十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyFourVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [run74])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [
            run75 + "bcdfg" + run75 + "bc", run75 + run75 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 75 位起七十五连元音"),
            ("b", "倒数第 76 位起七十五连元音"),
            ("bc", "倒数第 77 位起七十五连元音"),
            ("bcd", "倒数第 78 位起七十五连元音"),
            ("bcdf", "倒数第 79 位+起七十五连元音"),
            ("bcdfg", "倒数第 79 位+起七十五连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [run75 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(repeating: "aeiou", count: 7) + "y" + String(repeating: "aeiou", count: 8)
        let separatedUppercase = run75.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastQuinquaseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
