//! 生词本英文单词首个五十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let consonants = String(repeating: "bcdfg", count: 11) + "bcd"
        XCTAssertEqual(consonants.count, 58)
        let result = WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: [consonants, "a" + consonants, "ae" + consonants, "aei" + consonants, "aeio" + consonants, "aeiou" + consonants, "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起五十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let consonants = String(repeating: "bcdfg", count: 11) + "bcd"
        let hyphenatedUppercase = consonants.uppercased().map(String.init).joined(separator: "-")
        let result = WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: [hyphenatedUppercase, consonants.uppercased(), "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testRequiresExactlyFiftyEightConsecutiveConsonants() {
        let consonants = String(repeating: "bcdfg", count: 11) + "bcd"
        XCTAssertEqual(consonants.count, 58)
        let result = WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: [String(consonants.dropLast()), consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let consonants = String(repeating: "bcdfg", count: 11) + "bcd"
        let result = WordbookEnglishFirstOctoquinquagintupleConsonantPositionDistribution(words: [consonants, "aeiou" + consonants])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
