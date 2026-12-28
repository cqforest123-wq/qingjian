//! 生词本英文单词首个六十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnsexagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let consonants = String(repeating: "bcdfg", count: 13)
        XCTAssertEqual(consonants.count, 65)
        let result = WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: [consonants, "a" + consonants, "ae" + consonants, "aei" + consonants, "aeio" + consonants, "aeiou" + consonants, "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起六十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let consonants = String(repeating: "bcdfg", count: 13)
        let hyphenatedUppercase = consonants.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: [hyphenatedUppercase, consonants.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlySixtyOneConsecutiveConsonants() {
        let consonants = String(repeating: "bcdfg", count: 13)
        XCTAssertEqual(consonants.count, 65)
        let result = WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: [String(consonants.prefix(60)), String(consonants.prefix(61))])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let consonants = String(repeating: "bcdfg", count: 13)
        let result = WordbookEnglishFirstUnsexagintupleConsonantPositionDistribution(words: [consonants, "aeiou" + consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起六十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
