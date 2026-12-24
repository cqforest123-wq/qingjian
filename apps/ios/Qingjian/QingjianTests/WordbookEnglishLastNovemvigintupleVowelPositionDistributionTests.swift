//! 生词本英文单词末个二十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemvigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeio 倒数第29位起二十九连元音；aeiouaeiouaeiouaeiouaeiouaeiob、aeiouaeiouaeiouaeiouaeiouaeioc 倒数第30位起；aeiouaeiouaeiouaeiouaeiouaeiobb 倒数第31位起；aeiouaeiouaeiouaeiouaeiouaeiobbb 倒数第32位起；aeiouaeiouaeiouaeiouaeiouaeiobbbb 倒数第33位+起；ababa 无二十九连元音；123 与空串无效。
        let result = WordbookEnglishLastNovemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiouaeiob", "aeiouaeiouaeiouaeiouaeiouaeioc", "aeiouaeiouaeiouaeiouaeiouaeiobb", "aeiouaeiouaeiouaeiouaeiouaeiobbb", "aeiouaeiouaeiouaeiouaeiouaeiobbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 30 位起二十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemvigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeio 倒数第29位起二十九连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIO 大写同样倒数第29位起；bcdfg 无二十九连元音。
        let result = WordbookEnglishLastNovemvigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiobbbb 倒数第33位+起二十九连元音；aeiouaeiouaeiouaeiouaeiouaeio 倒数第29位起，并列取最前。
        let result = WordbookEnglishLastNovemvigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiobbbb", "aeiouaeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 29 位起二十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
