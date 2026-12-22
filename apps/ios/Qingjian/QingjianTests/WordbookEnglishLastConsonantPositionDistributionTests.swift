//! 生词本英文单词末个辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // baker 末辅音 r 倒1；apple l 倒2；aeib b 倒1；aeiou 无辅音；
        // rhythm m 倒1；123 与空串无效。
        let result = WordbookEnglishLastConsonantPositionDistribution(words: ["baker", "apple", "aeib", "aeiou", "rhythm", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [3, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 7)
        XCTAssertEqual(result.peakLabel, "倒数第 1 位")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersIgnoresCaseAndYIsConsonant() {
        // SKY 末辅音 y 倒1；A-E! 无辅音；Apple l 倒2；aeiou 无辅音。
        let result = WordbookEnglishLastConsonantPositionDistribution(words: ["SKY", "A-E!", "Apple", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthOrLaterFromEndAndPeakTieUsesFirstBucket() {
        // baeiou 末辅音 b 倒6 归倒5+；baker r 倒1，并列取最前。
        let result = WordbookEnglishLastConsonantPositionDistribution(words: ["baeiou", "baker"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 1 位")
        XCTAssertTrue(result.reconciles)
    }
}
