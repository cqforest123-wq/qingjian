//! 生词本英文单词末个辅音连排位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastConsonantRunPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // east 倒数第2位起辅音连排；asta、absta 倒数第3位起；stop 倒数第4位起；staea 倒数第5位起；staeae 倒数第6位+起；ababa 无辅音连排；123 与空串无效。
        let result = WordbookEnglishLastConsonantRunPositionDistribution(words: ["east", "asta", "absta", "stop", "staea", "staeae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 3 位起辅音连排")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastConsonantRunPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // S-t 忽略连字符后 st 倒数第2位起辅音连排；Sky 中 ky 双辅音（y 按辅音计）倒数第2位起；aeiou 无辅音连排。
        let result = WordbookEnglishLastConsonantRunPositionDistribution(words: ["S-t", "Sky", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testSixthPositionAndPeakTieUsesFirstBucket() {
        // staeae 倒数第6位+起辅音连排；east 倒数第2位起，并列取最前。
        let result = WordbookEnglishLastConsonantRunPositionDistribution(words: ["staeae", "east"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 2 位起辅音连排")
        XCTAssertTrue(result.reconciles)
    }
}
