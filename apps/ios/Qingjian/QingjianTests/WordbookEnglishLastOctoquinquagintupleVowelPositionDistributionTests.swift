//! 生词本英文单词末个五十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctoquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run58 = String(repeating: "aeiou", count: 11) + "aei"
    private let run57 = String(repeating: "aeiou", count: 11) + "ae"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: [
            run58, run58 + "b", run58 + "bc", run58 + "bcd", run58 + "bcdf", run58 + "bcdfg", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 62 位+起五十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run58.uppercased().map { String($0) }.joined(separator: "-")
        let result = WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: [separated, run58.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyEightConsecutiveVowelsMatchesAndFiftySevenDoesNot() {
        let result = WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: [run58, run57])
        XCTAssertEqual(run58.count, 58)
        XCTAssertEqual(run57.count, 57)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastOctoquinquagintupleVowelPositionDistribution(words: [run58, run58 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 58 位起五十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
