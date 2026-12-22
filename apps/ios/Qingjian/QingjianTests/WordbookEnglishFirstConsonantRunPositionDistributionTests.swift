//! 生词本英文单词首个辅音连排位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstConsonantRunPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // stop 第1位起辅音连排；apple、english 第2位起；aesta 第3位起；abasta 第4位起；aeaest 第5位起；ababa 无辅音连排；123 与空串无效。
        let result = WordbookEnglishFirstConsonantRunPositionDistribution(words: ["stop", "apple", "english", "aesta", "abasta", "aeaest", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起辅音连排")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstConsonantRunPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // S-t 忽略连字符后 st 第1位起辅音连排；Sky 中 sk 双辅音（y 按辅音计）第1位起；aeiou 无辅音连排。
        let result = WordbookEnglishFirstConsonantRunPositionDistribution(words: ["S-t", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaest 第5位起辅音连排；stop 第1位起，并列取最前。
        let result = WordbookEnglishFirstConsonantRunPositionDistribution(words: ["aeaest", "stop"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起辅音连排")
        XCTAssertTrue(result.reconciles)
    }
}
