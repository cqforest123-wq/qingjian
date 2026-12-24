//! 生词本英文单词末个三十三连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastTritrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaei 倒数第32位起三十三连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeiib、aeiouaeiouaeiouaeiouaeiouaeiouaeiic 倒数第33位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiibb 倒数第34位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiibbb 倒数第35位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiibbbb 倒数第36位+起；ababa 无三十三连元音；123 与空串无效。
        let result = WordbookEnglishLastTritrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaei", "aeiouaeiouaeiouaeiouaeiouaeiouaeiib", "aeiouaeiouaeiouaeiouaeiouaeiouaeiic", "aeiouaeiouaeiouaeiouaeiouaeiouaeiibb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiibbb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiibbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 34 位起三十三连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastTritrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaei 倒数第32位起三十三连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEI 大写同样倒数第32位起；bcdfg 无三十三连元音。
        let result = WordbookEnglishLastTritrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeiibbbb 倒数第36位+起三十三连元音；aeiouaeiouaeiouaeiouaeiouaeiouaei 倒数第32位起，并列取最前。
        let result = WordbookEnglishLastTritrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiibbbb", "aeiouaeiouaeiouaeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 33 位起三十三连元音")
        XCTAssertTrue(result.reconciles)
    }
}
