//! 生词本英文单词末个五十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run54 = String(repeating: "aeiou", count: 10) + "aeio"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution(words: [
            run54, run54 + "b", run54 + "b", run54 + "bc", run54 + "bcd", run54 + "bcdf", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 55 位起五十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution(words: [
            run54.uppercased().map { String($0) }.joined(separator: "-"), run54.uppercased(), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastQuattuorquinquagintupleVowelPositionDistribution(words: [
            run54, run54 + "bcdf"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 54 位起五十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
