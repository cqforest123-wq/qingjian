//! 生词本英文单词首个三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTripleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeon 第1位起三连元音（aeo）；beautiful（eau）、queue（ueu）第2位起；bbaei 第3位起；bbbaei 第4位起；bbbbaei 第5位起；ababa 无三连元音；123 与空串无效。
        let result = WordbookEnglishFirstTripleVowelPositionDistribution(words: ["aeon", "beautiful", "queue", "bbaei", "bbbaei", "bbbbaei", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTripleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i 忽略连字符后 aei 第1位起三连元音；queueing 中 ueu 第2位起；sky 无三连元音（y 按辅音计）。
        let result = WordbookEnglishFirstTripleVowelPositionDistribution(words: ["A-e-i", "queueing", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaei 第5位起三连元音；aeon 第1位起，并列取最前。
        let result = WordbookEnglishFirstTripleVowelPositionDistribution(words: ["bbbbaei", "aeon"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
