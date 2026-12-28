//! 生词本英文单词末个六十一连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnsexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run61 = String(repeating: "aeiou", count: 12) + "a"
    private let run60 = String(repeating: "aeiou", count: 12)

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [
            run61, run61 + "b", run61 + "bc", run61 + "bcd", run61 + "bcdf", run61 + "bcdfg", run60, "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 65 位+起六十一连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPureInvalidWordsAreCountedAsInvalid() {
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: ["123", "!?", "汉字", ""])
        XCTAssertEqual(result.invalidCount, 4)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 0])
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyOneConsecutiveVowelsAtWordEndAndStart() {
        let prefix = "bcdfg"
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [run61, run61 + prefix])
        XCTAssertEqual(run61.count, 61)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyConsecutiveVowelsHasNoMatchingWindow() {
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [run60])
        XCTAssertEqual(run60.count, 60)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testMultipleWindowsUseTheLastWindow() {
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [run61 + "bcdfg" + run61])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndSeparators() {
        let separated = run61.uppercased().map { String($0) }.joined(separator: "-_")
        let result = WordbookEnglishLastUnsexagintupleVowelPositionDistribution(words: [separated, run61.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
