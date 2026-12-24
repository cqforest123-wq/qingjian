//! 生词本英文单词首个三十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTritrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaei 第1位起三十三连元音；baeiouaeiouaeiouaeiouaeiouaeiouaei、caeiouaeiouaeiouaeiouaeiouaeiouaei 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeiouaei 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeiouaei 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeiouaei 第5位+起；ababa 无三十三连元音；123 与空串无效。
        let result = WordbookEnglishFirstTritrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaei", "baeiouaeiouaeiouaeiouaeiouaeiouaei", "caeiouaeiouaeiouaeiouaeiouaeiouaei", "bbaeiouaeiouaeiouaeiouaeiouaeiouaei", "bbbaeiouaeiouaeiouaeiouaeiouaeiouaei", "bbbbaeiouaeiouaeiouaeiouaeiouaeiouaei", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTritrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaei 第1位起三十三连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEI 大写同样第1位起；bcdfg 无三十三连元音。
        let result = WordbookEnglishFirstTritrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeiouaei 第5位+起三十三连元音；aeiouaeiouaeiouaeiouaeiouaeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstTritrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
