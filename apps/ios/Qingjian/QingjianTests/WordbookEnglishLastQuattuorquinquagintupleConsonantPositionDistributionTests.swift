//! 生词本英文单词末个五十四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let c = String(repeating: "bcdfg", count: 10) + "bcdf"
        XCTAssertEqual(c.count, 54)
        let result = WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution(words: [c, c + "a", c + "e", c + "ae", c + "aei", c + "aeio", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 55 位起五十四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let c = String(repeating: "bcdfg", count: 10) + "bcdf"
        let result = WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution(words: [c.uppercased().map(String.init).joined(separator: "-"), c.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let c = String(repeating: "bcdfg", count: 10) + "bcdf"
        let result = WordbookEnglishLastQuattuorquinquagintupleConsonantPositionDistribution(words: [c + "aeio", c])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 54 位起五十四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
