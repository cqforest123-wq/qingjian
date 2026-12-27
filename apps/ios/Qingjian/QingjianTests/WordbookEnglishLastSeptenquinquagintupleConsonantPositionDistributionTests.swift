//! 生词本英文单词末个五十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let c = String(repeating: "bcdfg", count: 11) + "bc"
        XCTAssertEqual(c.count, 57)
        let result = WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: [c, c + "a", c + "ae", c + "aei", c + "aeio", c + "aeiou", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 61 位+起五十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let c = String(repeating: "bcdfg", count: 11) + "bc"
        let result = WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: [c.uppercased().map(String.init).joined(separator: "-"), c.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftySevenConsonantsMatchesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bc"
        XCTAssertEqual(c.count, 57)
        let result = WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: [String(c.dropLast()), c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.peakLabel, "倒数第 57 位起五十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 11) + "bc"
        XCTAssertEqual(c.count, 57)
        let result = WordbookEnglishLastSeptenquinquagintupleConsonantPositionDistribution(words: [c + "aeio", c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 57 位起五十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
