//! 生词本英文单词末个双写字母位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDoubleLetterPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcc 末个双写 cc 起始字母倒数第2位；book 的 oo 倒数第3位；apple 的 pp 倒数第4位；
        // aabcd 的 aa 倒数第5位；aabcde 的 aa 倒数第6位；abc 无双写；123 与空串无效。
        let result = WordbookEnglishLastDoubleLetterPositionDistribution(words: ["abcc", "book", "apple", "aabcd", "aabcde", "abc", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "倒数第 2 位起双写")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDoubleLetterPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-a 忽略连字符后 aa 起始字母倒数第2位；Sky、aeiou 无双写。
        let result = WordbookEnglishLastDoubleLetterPositionDistribution(words: ["A-a", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testUsesLastPairAndPeakTieUsesFirstBucket() {
        // aabb 取末个双写 bb（倒数第2位）而非 aa；aabcde 倒数第6位，并列取最前。
        let result = WordbookEnglishLastDoubleLetterPositionDistribution(words: ["aabb", "aabcde"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 2 位起双写")
        XCTAssertTrue(result.reconciles)
    }
}
