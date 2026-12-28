//! 生词本英文单词末个五十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let c = String(repeating: "bcdfg", count: 11) + "bcdf"
        XCTAssertEqual(c.count, 59)
        let result = WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: [c, c + "a", c + "ae", c + "aei", c + "aeio", c + "aeiou", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 63 位+起五十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let c = String(repeating: "bcdfg", count: 11) + "bcdf"
        let result = WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: [c.uppercased().map(String.init).joined(separator: "-"), c.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyNineConsonantsMatchesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bcdf"
        XCTAssertEqual(c.count, 59)
        let result = WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: [String(c.dropLast()), c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "倒数第 59 位起五十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bcdf"
        XCTAssertEqual(c.count, 59)
        let result = WordbookEnglishLastNovemquinquagintupleConsonantPositionDistribution(words: [c + "aeio", c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 59 位起五十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
