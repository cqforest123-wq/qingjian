//! 生词本英文单词首个二十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuovigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouae 第1位起二十二连元音；baeiouaeiouaeiouaeiouae、caeiouaeiouaeiouaeiouae 第2位起；bcaeiouaeiouaeiouaeiouae 第3位起；bcbaeiouaeiouaeiouaeiouae 第4位起；bcbcaeiouaeiouaeiouaeiouae 第5位+起；bcdfg 无二十二连元音；123 与空串无效。
        let result = WordbookEnglishFirstDuovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouae", "baeiouaeiouaeiouaeiouae", "caeiouaeiouaeiouaeiouae", "bcaeiouaeiouaeiouaeiouae", "bcbaeiouaeiouaeiouaeiouae", "bcbcaeiouaeiouaeiouaeiouae", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuovigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouae 第1位起二十二连元音；AEIOUAEIOUAEIOUAEIOUAE 大写同样第1位起；bcdfg 无二十二连元音。
        let result = WordbookEnglishFirstDuovigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcbcaeiouaeiouaeiouaeiouae 第5位+起二十二连元音；aeiouaeiouaeiouaeiouae 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuovigintupleVowelPositionDistribution(words: ["bcbcaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
