//! 生词本英文单词首个五十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let vowels54 = String((String(repeating: "aeiou", count: 11)).prefix(54))
        let result = WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: [
            vowels54,
            "b" + vowels54,
            "c" + vowels54,
            "bc" + vowels54,
            "bcd" + vowels54,
            "bcdf" + vowels54,
            "bcdfg",
            "123",
            ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起五十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testFiftyThreeVowelsDoNotMeetTheFiftyFourVowelWindow() {
        let vowels53 = String((String(repeating: "aeiou", count: 11)).prefix(53))
        let result = WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: [vowels53])
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let vowels54 = String((String(repeating: "AEIOU", count: 11)).prefix(54))
        let separatedVowels54 = String((String(repeating: "A-E-I-O-U-", count: 11)).prefix(107))
        let result = WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: [separatedVowels54, vowels54, "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let vowels54 = String((String(repeating: "aeiou", count: 11)).prefix(54))
        let result = WordbookEnglishFirstQuattuorquinquagintupleVowelPositionDistribution(words: ["bcdf" + vowels54, vowels54])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
