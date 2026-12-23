//! 生词本英文单词末个二十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTrevigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaei 倒数第23位起二十三连元音；aeiouaeiouaeiouaeiouaeib、aeiouaeiouaeiouaeiouaeic 倒数第24位起；aeiouaeiouaeiouaeiouaeibc 倒数第25位起；aeiouaeiouaeiouaeiouaeibcb 倒数第26位起；aeiouaeiouaeiouaeiouaeibcbb 倒数第27位+起；ababa 无二十三连元音；123 与空串无效。
        let result = WordbookEnglishLastTrevigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaeib", "aeiouaeiouaeiouaeiouaeic", "aeiouaeiouaeiouaeiouaeibc", "aeiouaeiouaeiouaeiouaeibcb", "aeiouaeiouaeiouaeiouaeibcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 24 位起二十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTrevigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaei 倒数第23位起二十三连元音；AEIOUAEIOUAEIOUAEIOUAEI 大写同样倒数第23位起；bcdfg 无二十三连元音。
        let result = WordbookEnglishLastTrevigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeibcbb 倒数第27位+起二十三连元音；aeiouaeiouaeiouaeiouaei 倒数第23位起，并列取最前。
        let result = WordbookEnglishLastTrevigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeibcbb", "aeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 23 位起二十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
