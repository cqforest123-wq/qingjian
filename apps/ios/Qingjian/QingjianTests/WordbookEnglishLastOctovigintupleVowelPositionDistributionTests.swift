//! 生词本英文单词末个二十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctovigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaei 倒数第28位起二十八连元音；aeiouaeiouaeiouaeiouaeiouaeib、aeiouaeiouaeiouaeiouaeiouaeic 倒数第29位起；aeiouaeiouaeiouaeiouaeiouaeibc 倒数第30位起；aeiouaeiouaeiouaeiouaeiouaeibcb 倒数第31位起；aeiouaeiouaeiouaeiouaeiouaeibcbb 倒数第32位+起；bcbcb 无二十八连元音；123 与空串无效。
        let result = WordbookEnglishLastOctovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaeiouaeib", "aeiouaeiouaeiouaeiouaeiouaeic", "aeiouaeiouaeiouaeiouaeiouaeibc", "aeiouaeiouaeiouaeiouaeiouaeibcb", "aeiouaeiouaeiouaeiouaeiouaeibcbb", "bcbcb", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 29 位起二十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctovigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaei 倒数第28位起二十八连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEI 大写同样倒数第28位起；bcdfg 无二十八连元音。
        let result = WordbookEnglishLastOctovigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeibcbb 倒数第32位+起二十八连元音；aeiouaeiouaeiouaeiouaeiouaei 倒数第28位起，并列取最前。
        let result = WordbookEnglishLastOctovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeibcbb", "aeiouaeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 28 位起二十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
