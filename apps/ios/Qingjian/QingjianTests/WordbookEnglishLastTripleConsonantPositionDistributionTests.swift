//! 生词本英文单词末个三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTripleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // first 末个三连辅音 rst 倒数第3位起；astra（str）、apple（ppl）倒数第4位起；straa 倒数第5位起；straaa 倒数第6位起；straaaa 倒数第7位起；ababa 无三连辅音；123 与空串无效。
        let result = WordbookEnglishLastTripleConsonantPositionDistribution(words: ["first", "astra", "apple", "straa", "straaa", "straaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 4 位起三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTripleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // S-t-r 忽略连字符后 str 倒数第3位起三连辅音；Sky 中 sky 三连辅音（y 按辅音计）倒数第3位起；aeiou 无三连辅音。
        let result = WordbookEnglishLastTripleConsonantPositionDistribution(words: ["S-t-r", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSeventhFromEndAndPeakTieUsesFirstBucket() {
        // straaaa 倒数第7位起三连辅音；first 倒数第3位起，并列取最前。
        let result = WordbookEnglishLastTripleConsonantPositionDistribution(words: ["straaaa", "first"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 3 位起三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
