//! 生词本英文单词末个五十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptenquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run57 = String(repeating: "aeiou", count: 11) + "ae"
    private let run56 = String(repeating: "aeiou", count: 11) + "a"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: [
            run57, run57 + "b", run57 + "bc", run57 + "bcd", run57 + "bcdf", run57 + "bcdfg", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 61 位+起五十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run57.uppercased().map { String($0) }.joined(separator: "-")
        let result = WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: [separated, run57.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftySevenConsecutiveVowelsMatchesAndFiftySixDoesNot() {
        let result = WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: [run57, run56])
        XCTAssertEqual(run57.count, 57)
        XCTAssertEqual(run56.count, 56)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastSeptenquinquagintupleVowelPositionDistribution(words: [run57, run57 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 57 位起五十七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
