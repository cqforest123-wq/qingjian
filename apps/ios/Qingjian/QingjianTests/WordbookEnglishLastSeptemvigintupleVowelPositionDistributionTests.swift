//! 生词本英文单词末个二十七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptemvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouae 倒数第27位起二十七连元音；aeiouaeiouaeiouaeiouaeiouaeb、aeiouaeiouaeiouaeiouaeiouaec 倒数第28位起；aeiouaeiouaeiouaeiouaeiouaebc 倒数第29位起；aeiouaeiouaeiouaeiouaeiouaebcb 倒数第30位起；aeiouaeiouaeiouaeiouaeiouaebcbb 倒数第31位+起；ababa 无二十七连元音；123 与空串无效。
        let result = WordbookEnglishLastSeptemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouaeb", "aeiouaeiouaeiouaeiouaeiouaec", "aeiouaeiouaeiouaeiouaeiouaebc", "aeiouaeiouaeiouaeiouaeiouaebcb", "aeiouaeiouaeiouaeiouaeiouaebcbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 28 位起二十七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptemvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouaeiouae 倒数第27位起二十七连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAE 大写同样倒数第27位起；bcdfg 无二十七连元音。
        let result = WordbookEnglishLastSeptemvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaebcbb 倒数第31位+起二十七连元音；aeiouaeiouaeiouaeiouaeiouae 倒数第27位起，并列取最前。
        let result = WordbookEnglishLastSeptemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaebcbb", "aeiouaeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 27 位起二十七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
