//! 生词本英文单词末个五十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run55 = String(repeating: "aeiou", count: 11)

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: [
            run55, run55 + "b", run55 + "b", run55 + "bc", run55 + "bcd", run55 + "bcde", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 56 位起五十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: [
            run55.uppercased().map { String($0) }.joined(separator: "-"), run55.uppercased(), "bcdfg"
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyFiveConsecutiveVowels() {
        let run54 = String(repeating: "aeiou", count: 10) + "aeio"
        let result = WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: [run54, run55])
        XCTAssertEqual(run54.count, 54)
        XCTAssertEqual(run55.count, 55)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastQuinquinquagintupleVowelPositionDistribution(words: [
            run55, run55 + "bcdef"
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 55 位起五十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
