//! 生词本英文单词末个六十三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTresexagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run63 = String(repeating: "bcdfg", count: 12) + "bcd"
    private let run62 = String(repeating: "bcdfg", count: 12) + "bc"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [
            run63, run63 + "a", run63 + "ae", run63 + "aei", run63 + "aeio", run63 + "aeiou", run62, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 67 位+起六十三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [run63, run63 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyTwoConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [run62])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [run63 + "aeiou" + run63])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run63.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: [separated, run63.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastTresexagintupleConsonantPositionDistribution(words: ["y" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
