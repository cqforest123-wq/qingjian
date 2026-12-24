//! 生词本英文单词末个三十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuotrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouae 倒数第32位起三十二连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeb、aeiouaeiouaeiouaeiouaeiouaeiouaec 倒数第33位起；aeiouaeiouaeiouaeiouaeiouaeiouaebb 倒数第34位起；aeiouaeiouaeiouaeiouaeiouaeiouaebbb 倒数第35位起；aeiouaeiouaeiouaeiouaeiouaeiouaebbbb 倒数第36位+起；ababa 无三十二连元音；123 与空串无效。
        let result = WordbookEnglishLastDuotrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouaeiouaeb", "aeiouaeiouaeiouaeiouaeiouaeiouaec", "aeiouaeiouaeiouaeiouaeiouaeiouaebb", "aeiouaeiouaeiouaeiouaeiouaeiouaebbb", "aeiouaeiouaeiouaeiouaeiouaeiouaebbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 33 位起三十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuotrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouae 倒数第32位起三十二连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAE 大写同样倒数第32位起；bcdfg 无三十二连元音。
        let result = WordbookEnglishLastDuotrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaebbbb 倒数第36位+起三十二连元音；aeiouaeiouaeiouaeiouaeiouaeiouae 倒数第32位起，并列取最前。
        let result = WordbookEnglishLastDuotrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaebbbb", "aeiouaeiouaeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 32 位起三十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
