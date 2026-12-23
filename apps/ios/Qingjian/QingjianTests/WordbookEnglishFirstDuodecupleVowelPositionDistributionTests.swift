//! 生词本英文单词首个十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuodecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouae 第1位起十二连元音；baeiouaeiouae、caeiouaeiouae 第2位起；bbaeiouaeiouae 第3位起；bbbaeiouaeiouae 第4位起；bbbbaeiouaeiouae 第5位起；ababa 无十二连元音；123 与空串无效。
        let result = WordbookEnglishFirstDuodecupleVowelPositionDistribution(words: ["aeiouaeiouae", "baeiouaeiouae", "caeiouaeiouae", "bbaeiouaeiouae", "bbbaeiouaeiouae", "bbbbaeiouaeiouae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuodecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e-i-o-u-a-e 忽略连字符后 aeiouaeiouae 第1位起十二连元音；queueiaeiouae 中 ueueiaeiouae 第2位起十二连元音；sky 无十二连元音（y 按辅音计）。
        let result = WordbookEnglishFirstDuodecupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e-i-o-u-a-e", "queueiaeiouae", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouae 第5位起十二连元音；aeiouaeiouae 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuodecupleVowelPositionDistribution(words: ["bbbbaeiouaeiouae", "aeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
