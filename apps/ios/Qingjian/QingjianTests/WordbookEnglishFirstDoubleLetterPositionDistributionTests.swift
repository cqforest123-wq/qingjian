//! 生词本英文单词首个双写字母位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDoubleLetterPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aab 第1位起双写；book、apple 第2位起；abcc 第3位起；abcdd 第4位起；abcdee 第5位起；abc 无双写；123 与空串无效。
        let result = WordbookEnglishFirstDoubleLetterPositionDistribution(words: ["aab", "book", "apple", "abcc", "abcdd", "abcdee", "abc", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起双写")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDoubleLetterPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-a 忽略连字符后 aa 第1位起双写；Sky、aeiou 无双写。
        let result = WordbookEnglishFirstDoubleLetterPositionDistribution(words: ["A-a", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 0, 2])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // abcdee 第5位起双写；aab 第1位起，并列取最前。
        let result = WordbookEnglishFirstDoubleLetterPositionDistribution(words: ["abcdee", "aab"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起双写")
        XCTAssertTrue(result.reconciles)
    }
}
