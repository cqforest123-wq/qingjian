//! 生词本英文单词首个十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTredecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaei 第1位起十三连元音；baeiouaeiouaei、caeiouaeiouaei 第2位起；bbaeiouaeiouaei 第3位起；bbbaeiouaeiouaei 第4位起；bbbbaeiouaeiouaei 第5位起；ababa 无十三连元音；123 与空串无效。
        let result = WordbookEnglishFirstTredecupleVowelPositionDistribution(words: ["aeiouaeiouaei", "baeiouaeiouaei", "caeiouaeiouaei", "bbaeiouaeiouaei", "bbbaeiouaeiouaei", "bbbbaeiouaeiouaei", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTredecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e-i 忽略连字符后 aeiouaeiouaei 第1位起十三连元音；queueiaeiouaei 中 ueueiaeiouaei 第2位起十三连元音；sky 无十三连元音（y 按辅音计）。
        let result = WordbookEnglishFirstTredecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e-i", "queueiaeiouaei", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaei 第5位起十三连元音；aeiouaeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstTredecupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaei", "aeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
