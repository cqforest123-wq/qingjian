//! 生词本英文单词末个六十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuosexagintupleConsonantPositionDistributionTests: XCTestCase {
    private let run62 = String(repeating: "bcdfg", count: 12) + "bc"
    private let run61 = String(repeating: "bcdfg", count: 12) + "b"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [
            run62, run62 + "a", run62 + "ae", run62 + "aei", run62 + "aeio", run62 + "aeiou", run61, "aeiou", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 2])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.peakLabel, "倒数第 66 位+起六十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testOnlyInvalidWords() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: ["123", "你好", ""])
        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage, 100)
        XCTAssertTrue(result.rows.allSatisfy { $0.count == 0 })
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testWindowAtWordEndAndBeginning() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [run62, run62 + "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testSixtyOneConsonantsDoNotFormWindow() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [run61])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLastOfMultipleWindowsWins() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [run62 + "aeiou" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run62.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: [separated, run62.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testYCountsAsConsonantWhenFindingWindow() {
        let result = WordbookEnglishLastDuosexagintupleConsonantPositionDistribution(words: ["y" + run62])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }
}
