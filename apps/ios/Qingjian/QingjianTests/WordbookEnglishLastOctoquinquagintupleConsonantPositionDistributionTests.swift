//! 生词本英文单词末个五十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctoquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let c = String(repeating: "bcdfg", count: 11) + "bcd"
        XCTAssertEqual(c.count, 58)
        let result = WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: [c, c + "a", c + "ae", c + "aei", c + "aeio", c + "aeiou", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 62 位+起五十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let c = String(repeating: "bcdfg", count: 11) + "bcd"
        let result = WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: [c.uppercased().map(String.init).joined(separator: "-"), c.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyEightConsonantsMatchesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bcd"
        XCTAssertEqual(c.count, 58)
        let result = WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: [String(c.dropLast()), c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "倒数第 58 位起五十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bcd"
        XCTAssertEqual(c.count, 58)
        let result = WordbookEnglishLastOctoquinquagintupleConsonantPositionDistribution(words: [c + "aeio", c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 58 位起五十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
