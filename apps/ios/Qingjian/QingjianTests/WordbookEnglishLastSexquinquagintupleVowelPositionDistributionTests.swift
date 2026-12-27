//! 生词本英文单词末个五十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexquinquagintupleVowelPositionDistributionTests: XCTestCase {
    private let run56 = String(repeating: "aeiou", count: 11) + "a"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: [
            run56, run56 + "b", run56 + "bc", run56 + "bcd", run56 + "bcdf", run56 + "bcdfg", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 60 位+起五十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run56.uppercased().map { String($0) }.joined(separator: "-")
        let result = WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: [separated, run56.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftySixConsecutiveVowelsMatchesAndFiftyFiveDoesNot() {
        let run55 = String(repeating: "aeiou", count: 11)
        let result = WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: [run56, run55])
        XCTAssertEqual(run56.count, 56)
        XCTAssertEqual(run55.count, 55)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastSexquinquagintupleVowelPositionDistribution(words: [run56, run56 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 56 位起五十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
