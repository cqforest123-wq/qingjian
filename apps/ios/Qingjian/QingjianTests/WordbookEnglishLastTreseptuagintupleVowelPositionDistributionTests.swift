//! 生词本英文单词末个七十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTreseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run73 = String(repeating: "aeiou", count: 14) + "aei"
    private let run72 = String(repeating: "aeiou", count: 14) + "ae"

    func testHandCalculatedSample() {
        XCTAssertEqual(run73.count, 73)
        XCTAssertEqual(run72.count, 72)
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [
            run73, run73 + "b", run73 + "bc", run73 + "bcd", run73 + "bcdf", run73 + "bcdfg", run72, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 77 位+起七十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run73, run73 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 73 位起七十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyTwoVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [run72])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [
            run73 + "bcdfg" + run73 + "bc", run73 + run73 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 73 位起七十三连元音"),
            ("b", "倒数第 74 位起七十三连元音"),
            ("bc", "倒数第 75 位起七十三连元音"),
            ("bcd", "倒数第 76 位起七十三连元音"),
            ("bcdf", "倒数第 77 位+起七十三连元音"),
            ("bcdfg", "倒数第 77 位+起七十三连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [run73 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(repeating: "aeiou", count: 7) + "y" + String(repeating: "aeiou", count: 8)
        let separatedUppercase = run73.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastTreseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
