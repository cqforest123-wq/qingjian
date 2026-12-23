//! 生词本英文单词首个二十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTrevigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaei 第1位起二十三连元音；baeiouaeiouaeiouaeiouaei、caeiouaeiouaeiouaeiouaei 第2位起；bcaeiouaeiouaeiouaeiouaei 第3位起；bcdaeiouaeiouaeiouaeiouaei 第4位起；bcdfaeiouaeiouaeiouaeiouaei 第5位+起；bcdfg 无二十三连元音；123 与空串无效。
        let result = WordbookEnglishFirstTrevigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaei", "baeiouaeiouaeiouaeiouaei", "caeiouaeiouaeiouaeiouaei", "bcaeiouaeiouaeiouaeiouaei", "bcdaeiouaeiouaeiouaeiouaei", "bcdfaeiouaeiouaeiouaeiouaei", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTrevigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaei 第1位起二十三连元音；AEIOUAEIOUAEIOUAEIOUAEI 大写同样第1位起；bcdfg 无二十三连元音。
        let result = WordbookEnglishFirstTrevigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfaeiouaeiouaeiouaeiouaei 第5位+起二十三连元音；aeiouaeiouaeiouaeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstTrevigintupleVowelPositionDistribution(words: ["bcdfaeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
