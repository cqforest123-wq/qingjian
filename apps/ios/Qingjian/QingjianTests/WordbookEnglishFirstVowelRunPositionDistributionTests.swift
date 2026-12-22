//! 生词本英文单词首个元音连排位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstVowelRunPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aero 第1位起元音连排；book、read 第2位起；bcae 第3位起；bcdae 第4位起；bcdfae 第5位起；abc 无元音连排；123 与空串无效。
        let result = WordbookEnglishFirstVowelRunPositionDistribution(words: ["aero", "book", "read", "bcae", "bcdae", "bcdfae", "abc", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起元音连排")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstVowelRunPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e 忽略连字符后 ae 第1位起元音连排；aeiou 第1位起；Sky 中 y 不算元音，无元音连排。
        let result = WordbookEnglishFirstVowelRunPositionDistribution(words: ["A-e", "aeiou", "Sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bcdfae 第5位起元音连排；aero 第1位起，并列取最前。
        let result = WordbookEnglishFirstVowelRunPositionDistribution(words: ["bcdfae", "aero"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起元音连排")
        XCTAssertTrue(result.reconciles)
    }
}
