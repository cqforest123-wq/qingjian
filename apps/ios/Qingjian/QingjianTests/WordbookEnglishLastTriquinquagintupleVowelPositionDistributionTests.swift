//! 生词本英文单词末个五十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTriquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run53 = String(repeating: "aeiou", count: 10) + "aei"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastTriquinquagintupleVowelPositionDistribution(words: [
            run53, run53 + "b", run53 + "b", run53 + "bc", run53 + "bcd", run53 + "bcdf", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 54 位起五十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTriquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastTriquinquagintupleVowelPositionDistribution(words: [
            run53.uppercased().map { String($0) }.joined(separator: "-"), run53.uppercased(), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastTriquinquagintupleVowelPositionDistribution(words: [
            run53, run53 + "bcdf"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 53 位起五十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
