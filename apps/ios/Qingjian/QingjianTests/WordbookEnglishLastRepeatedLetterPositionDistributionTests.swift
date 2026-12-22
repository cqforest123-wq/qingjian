//! 生词本英文单词末个重复字母位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastRepeatedLetterPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aa 倒数第2位；book 倒数第3位；apple/abcab 倒数第4位；abcdea 倒数第6位；abcd 无重复；123 与空串无效。
        let result = WordbookEnglishLastRepeatedLetterPositionDistribution(words: ["aa", "apple", "book", "abcab", "abcdea", "abcd", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 2, 0, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "倒数第 4 位首次重复")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastRepeatedLetterPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-a 忽略连字符后倒数第2位；APPLE 倒数第4位；Sky/aeiou 无重复。
        let result = WordbookEnglishLastRepeatedLetterPositionDistribution(words: ["A-a", "APPLE", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // abcda 倒数第5位；aa 倒数第2位，并列取最前。
        let result = WordbookEnglishLastRepeatedLetterPositionDistribution(words: ["abcda", "aa"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 1, 0, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 2 位首次重复")
        XCTAssertTrue(result.reconciles)
    }
}
