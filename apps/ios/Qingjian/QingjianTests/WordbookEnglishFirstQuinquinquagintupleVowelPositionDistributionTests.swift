//! 生词本英文单词首个五十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinquinquagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let vowels55 = String(repeating: "aeiou", count: 11)
        let result = WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: [
            vowels55,
            "b" + vowels55,
            "bc" + vowels55,
            "bcd" + vowels55,
            "bcdf" + vowels55,
            "bcdfg" + vowels55,
            "bcdfg",
            "123",
            ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 2, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 5 位+起五十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let vowels55 = String(repeating: "AEIOU", count: 11)
        let separatedVowels55 = String(repeating: "A-E-I-O-U-", count: 11)
        let result = WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: [separatedVowels55, vowels55, "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExactlyFiftyFiveVowelsMeetTheWindow() {
        let vowels54 = String((String(repeating: "aeiou", count: 11)).prefix(54))
        let vowels55 = String(repeating: "aeiou", count: 11)
        let result = WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: [vowels54, vowels55])
        XCTAssertEqual(vowels55.count, 55)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let vowels55 = String(repeating: "aeiou", count: 11)
        let result = WordbookEnglishFirstQuinquinquagintupleVowelPositionDistribution(words: ["bcdf" + vowels55, vowels55])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
