//! 生词本英文单词末个七十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctoseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run78 = String(repeating: "aeiou", count: 15) + "aei"
    private let run77 = String(repeating: "aeiou", count: 15) + "ae"

    func testHandCalculatedSample() {
        XCTAssertEqual(run78.count, 78)
        XCTAssertEqual(run77.count, 77)
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [
            run78, run78 + "b", run78 + "bc", run78 + "bcd", run78 + "bcdf", run78 + "bcdfg", run77, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 82 位+起七十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run78, run78 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 78 位起七十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventySevenVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [run77])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [
            run78 + "bcdfg" + run78 + "bc", run78 + run78 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 78 位起七十八连元音"),
            ("b", "倒数第 79 位起七十八连元音"),
            ("bc", "倒数第 80 位起七十八连元音"),
            ("bcd", "倒数第 81 位起七十八连元音"),
            ("bcdf", "倒数第 82 位+起七十八连元音"),
            ("bcdfg", "倒数第 82 位+起七十八连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [run78 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(run78.prefix(35)) + "y" + String(run78.dropFirst(35))
        let separatedUppercase = run78.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastOctoseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
