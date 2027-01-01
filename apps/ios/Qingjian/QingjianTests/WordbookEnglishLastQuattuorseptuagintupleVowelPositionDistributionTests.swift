//! 生词本英文单词末个七十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run74 = String(repeating: "aeiou", count: 14) + "aeio"
    private let run73 = String(repeating: "aeiou", count: 14) + "aei"

    func testHandCalculatedSample() {
        XCTAssertEqual(run74.count, 74)
        XCTAssertEqual(run73.count, 73)
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [
            run74, run74 + "b", run74 + "bc", run74 + "bcd", run74 + "bcdf", run74 + "bcdfg", run73, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 78 位+起七十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run74, run74 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 74 位起七十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyThreeVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [run73])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [
            run74 + "bcdfg" + run74 + "bc", run74 + run74 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 74 位起七十四连元音"),
            ("b", "倒数第 75 位起七十四连元音"),
            ("bc", "倒数第 76 位起七十四连元音"),
            ("bcd", "倒数第 77 位起七十四连元音"),
            ("bcdf", "倒数第 78 位+起七十四连元音"),
            ("bcdfg", "倒数第 78 位+起七十四连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [run74 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(repeating: "aeiou", count: 7) + "y" + String(repeating: "aeiou", count: 8)
        let separatedUppercase = run74.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastQuattuorseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
