//! 生词本英文单词末个六十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexagintupleVowelPositionDistributionTests: XCTestCase {
    private let run60 = String(repeating: "aeiou", count: 12)
    private let run59 = String(repeating: "aeiou", count: 11) + "aeio"

    func testHandCalculatedSample() {
        let result = WordbookEnglishLastSexagintupleVowelPositionDistribution(words: [
            run60, run60 + "b", run60 + "bc", run60 + "bcd", run60 + "bcdf", run60 + "bcdfg", "bcdfg", "123", ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 64 位+起六十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCaseAndSeparators() {
        let separated = run60.uppercased().map { String($0) }.joined(separator: "-")
        let result = WordbookEnglishLastSexagintupleVowelPositionDistribution(words: [separated, run60.uppercased(), "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlySixtyConsecutiveVowelsMatchesAndFiftyNineDoesNot() {
        let result = WordbookEnglishLastSexagintupleVowelPositionDistribution(words: [run60, run59])
        XCTAssertEqual(run60.count, 60)
        XCTAssertEqual(run59.count, 59)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishLastSexagintupleVowelPositionDistribution(words: [run60, run60 + "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 60 位起六十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
