//! 生词本英文单词首个二十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctovigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaei 第1位起二十八连元音；baeiouaeiouaeiouaeiouaeiouaei、caeiouaeiouaeiouaeiouaeiouaei 第2位起；bbaeiouaeiouaeiouaeiouaeiouaei 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaei 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaei 第5位+起；ababa 无二十八连元音；123 与空串无效。
        let result = WordbookEnglishFirstOctovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaei", "baeiouaeiouaeiouaeiouaeiouaei", "caeiouaeiouaeiouaeiouaeiouaei", "bbaeiouaeiouaeiouaeiouaeiouaei", "bbbaeiouaeiouaeiouaeiouaeiouaei", "bbbbaeiouaeiouaeiouaeiouaeiouaei", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctovigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaei 第1位起二十八连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEI 大写同样第1位起；bcdfg 无二十八连元音。
        let result = WordbookEnglishFirstOctovigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaei 第5位+起二十八连元音；aeiouaeiouaeiouaeiouaeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctovigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
