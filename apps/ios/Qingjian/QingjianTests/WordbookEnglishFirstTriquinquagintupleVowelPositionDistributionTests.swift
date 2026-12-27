//! 生词本英文单词首个五十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTriquinquagintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let vowels53 = String((String(repeating: "aeiou", count: 11)).prefix(53))
        let result = WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution(words: [
            vowels53,
            "b" + vowels53,
            "c" + vowels53,
            "bc" + vowels53,
            "bcd" + vowels53,
            "bcdf" + vowels53,
            "bcdfg",
            "123",
            ""
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起五十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let vowels53 = String((String(repeating: "AEIOU", count: 11)).prefix(53))
        let separatedVowels53 = String((String(repeating: "A-E-I-O-U-", count: 11)).prefix(105))
        let result = WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution(words: [separatedVowels53, vowels53, "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let vowels53 = String((String(repeating: "aeiou", count: 11)).prefix(53))
        let result = WordbookEnglishFirstTriquinquagintupleVowelPositionDistribution(words: ["bcdf" + vowels53, vowels53])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起五十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
