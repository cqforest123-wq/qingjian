//! 生词本英文单词末个七十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemseptuagintupleVowelPositionDistributionTests: XCTestCase {
    private let run79 = String(repeating: "aeiou", count: 15) + "aeio"
    private let run78 = String(repeating: "aeiou", count: 15) + "aei"

    func testHandCalculatedSample() {
        XCTAssertEqual(run79.count, 79)
        XCTAssertEqual(run78.count, 78)
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [
            run79, run79 + "b", run79 + "bc", run79 + "bcd", run79 + "bcdf", run79 + "bcdfg", run78, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.invalidPercentage, 20)
        XCTAssertEqual(result.rows.map(\.percentage), [10, 10, 10, 10, 20, 20])
        XCTAssertEqual(result.peakLabel, "倒数第 83 位+起七十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: ["123", "你好", "é", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: ["bcdfg" + run79, run79 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 79 位起七十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testSeventyEightVowelsDoNotFormWindow() {
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [run78])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "无七十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [
            run79 + "bcdfg" + run79 + "bc", run79 + run79 + "bc"
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 2, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEveryDistanceBucketBoundary() {
        let cases = [
            ("", "倒数第 79 位起七十九连元音"),
            ("b", "倒数第 80 位起七十九连元音"),
            ("bc", "倒数第 81 位起七十九连元音"),
            ("bcd", "倒数第 82 位起七十九连元音"),
            ("bcdf", "倒数第 83 位+起七十九连元音"),
            ("bcdfg", "倒数第 83 位+起七十九连元音")
        ]
        for (suffix, label) in cases {
            let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [run79 + suffix])
            XCTAssertEqual(result.peakLabel, label, "后缀 \(suffix)")
            XCTAssertTrue(result.reconciles)
        }
    }

    func testIgnoresCaseAndNonLettersAndTreatsYAsConsonant() {
        let interrupted = String(run79.prefix(35)) + "y" + String(run79.dropFirst(35))
        let separatedUppercase = run79.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastNovemseptuagintupleVowelPositionDistribution(words: [
            separatedUppercase + " 1B中", interrupted
        ])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
