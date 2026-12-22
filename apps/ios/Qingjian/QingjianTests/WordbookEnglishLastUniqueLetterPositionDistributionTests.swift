//! 生词本英文单词末个不重复字母位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUniqueLetterPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // apple 末个不重复 e 倒数第1位；book k 倒数第1位；aab b 倒数第1位；abcab c 倒数第3位；baaaa b 倒数第5位；aabb 无不重复；123 与空串无效。
        let result = WordbookEnglishLastUniqueLetterPositionDistribution(words: ["apple", "book", "aab", "abcab", "baaaa", "aabb", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [3, 0, 1, 0, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 8)
        XCTAssertEqual(result.peakLabel, "倒数第 1 位末次不重复")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUniqueLetterPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-a 忽略连字符后无不重复；Sky y 倒数第1位；aeiou u 倒数第1位。
        let result = WordbookEnglishLastUniqueLetterPositionDistribution(words: ["A-a", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthFromEndAndPeakTieUsesFirstBucket() {
        // caaaa 中 c 倒数第5位；ab 中 b 倒数第1位，并列取最前。
        let result = WordbookEnglishLastUniqueLetterPositionDistribution(words: ["caaaa", "ab"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 1 位末次不重复")
        XCTAssertTrue(result.reconciles)
    }
}
