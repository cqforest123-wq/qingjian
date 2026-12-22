//! 生词本英文单词首个不重复字母位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUniqueLetterPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // apple/book 第1位；aab/abcab 第3位；aaaab 第5位；aabb 无不重复；123 与空串无效。
        let result = WordbookEnglishFirstUniqueLetterPositionDistribution(words: ["apple", "book", "aab", "abcab", "aaaab", "aabb", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 2, 0, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "第 1 位首次不重复")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUniqueLetterPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-a 忽略连字符后无不重复；Sky/aeiou 第1位。
        let result = WordbookEnglishFirstUniqueLetterPositionDistribution(words: ["A-a", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aaaabc 首个不重复 b 在第5位；ab 第1位，并列取最前。
        let result = WordbookEnglishFirstUniqueLetterPositionDistribution(words: ["aaaabc", "ab"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位首次不重复")
        XCTAssertTrue(result.reconciles)
    }
}
