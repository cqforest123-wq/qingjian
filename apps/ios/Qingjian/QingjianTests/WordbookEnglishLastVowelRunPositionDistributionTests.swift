//! 生词本英文单词末个元音连排位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastVowelRunPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcae 倒数第2位起元音连排；book、read 倒数第3位起；aero 倒数第4位起；aebcd 倒数第5位起；aebcdf 倒数第6位起；abc 无元音连排；123 与空串无效。
        let result = WordbookEnglishLastVowelRunPositionDistribution(words: ["bcae", "book", "read", "aero", "aebcd", "aebcdf", "abc", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 3 位起元音连排")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastVowelRunPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-CAE 忽略连字符后 bcae 倒数第2位起元音连排；aeiou 末个相邻双元音 ou 倒数第2位起；Sky 中 y 不算元音，无元音连排。
        let result = WordbookEnglishLastVowelRunPositionDistribution(words: ["B-CAE", "aeiou", "Sky"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSixthPositionLastPairAndPeakTieUsesFirstBucket() {
        // aebcdf 倒数第6位起元音连排；bcae 倒数第2位起；aeioubc 取末个相邻双元音 ou，倒数第4位起；并列取最前。
        let result = WordbookEnglishLastVowelRunPositionDistribution(words: ["aebcdf", "bcae", "aeioubc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 2 位起元音连排")
        XCTAssertTrue(result.reconciles)
    }
}
