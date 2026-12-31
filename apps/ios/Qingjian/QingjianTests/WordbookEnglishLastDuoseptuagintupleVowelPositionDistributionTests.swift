//! 生词本英文单词末个七十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuoseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run72 = String(repeating: "aeiou", count: 14) + "ae"
    private let run71 = String(repeating: "aeiou", count: 14) + "a"

    func testHandCalculatedSample() {
        XCTAssertEqual(run72.count, 72)
        XCTAssertEqual(run71.count, 71)
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [
            run72, run72 + "b", run72 + "bc", run72 + "bcd", run72 + "bcdf", run72 + "bcdfg", run71, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 76 位+起七十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run72, run72 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 72 位起七十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyOneVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [run71])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [
            run72 + "bcdfg" + run72 + "bc", run72 + run72 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 72 位起七十二连元音"),
            ("b", "倒数第 73 位起七十二连元音"),
            ("bc", "倒数第 74 位起七十二连元音"),
            ("bcd", "倒数第 75 位起七十二连元音"),
            ("bcdf", "倒数第 76 位+起七十二连元音"),
            ("bcdfg", "倒数第 76 位+起七十二连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [run72 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let separatedUppercase = run72.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastDuoseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", run71 + "y"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
