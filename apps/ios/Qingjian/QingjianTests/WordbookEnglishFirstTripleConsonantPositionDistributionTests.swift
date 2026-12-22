//! 生词本英文单词首个三连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTripleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // street 第1位起三连辅音（str）；apple（ppl）、english（ngl）第2位起；aastra 第3位起；aeastra 第4位起；aeaastra 第5位起；ababa 无三连辅音；123 与空串无效。
        let result = WordbookEnglishFirstTripleConsonantPositionDistribution(words: ["street", "apple", "english", "aastra", "aeastra", "aeaastra", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTripleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // S-t-r 忽略连字符后 str 第1位起三连辅音；Sky 中 sky 三连辅音（y 按辅音计）第1位起；aeiou 无三连辅音。
        let result = WordbookEnglishFirstTripleConsonantPositionDistribution(words: ["S-t-r", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaastra 第5位起三连辅音；street 第1位起，并列取最前。
        let result = WordbookEnglishFirstTripleConsonantPositionDistribution(words: ["aeaastra", "street"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
