//! 生词本英文单词末个五十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run59 = String(repeating: "aeiou", count: 11) + "aeio"
    private let run58 = String(repeating: "aeiou", count: 11) + "aei"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: [
            run59, run59 + "b", run59 + "bc", run59 + "bcd", run59 + "bcdf", run59 + "bcdfg", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 63 位+起五十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run59.uppercased().map { String($0) }.joined(separator: "-")
        let result = WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: [separated, run59.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyNineConsecutiveVowelsMatchesAndFiftyEightDoesNot() {
        let result = WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: [run59, run58])
        XCTAssertEqual(run59.count, 59)
        XCTAssertEqual(run58.count, 58)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastNovemquinquagintupleVowelPositionDistribution(words: [run59, run59 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 59 位起五十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
