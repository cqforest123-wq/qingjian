//! 生词本英文单词末个二十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuovigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouae 倒数第22位起二十二连元音；aeiouaeiouaeiouaeiouaeb、aeiouaeiouaeiouaeiouaec 倒数第23位起；aeiouaeiouaeiouaeiouaebc 倒数第24位起；aeiouaeiouaeiouaeiouaebcb 倒数第25位起；aeiouaeiouaeiouaeiouaebcbb 倒数第26位+起；ababa 无二十二连元音；123 与空串无效。
        let result = WordbookEnglishLastDuovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeb", "aeiouaeiouaeiouaeiouaec", "aeiouaeiouaeiouaeiouaebc", "aeiouaeiouaeiouaeiouaebcb", "aeiouaeiouaeiouaeiouaebcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 23 位起二十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuovigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouae 倒数第22位起二十二连元音；AEIOUAEIOUAEIOUAEIOUAE 大写同样倒数第22位起；bcdfg 无二十二连元音。
        let result = WordbookEnglishLastDuovigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaebcbb 倒数第26位+起二十二连元音；aeiouaeiouaeiouaeiouae 倒数第22位起，并列取最前。
        let result = WordbookEnglishLastDuovigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaebcbb", "aeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 22 位起二十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
