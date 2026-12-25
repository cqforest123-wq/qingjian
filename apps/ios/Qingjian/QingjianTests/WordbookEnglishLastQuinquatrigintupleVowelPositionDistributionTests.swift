//! 生词本英文单词末个三十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuinquatrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeiou 倒数第35位起三十五连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeiouub、aeiouaeiouaeiouaeiouaeiouaeiouaeiouuc 倒数第36位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiouubb 倒数第37位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbb 倒数第38位起；aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbbb 倒数第39位+起；ababa 无三十五连元音；123 与空串无效。
        let result = WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouub", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouuc", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouubb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 36 位起三十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaeiou 倒数第35位起三十五连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOU 大写同样倒数第35位起；bcdfg 无三十五连元音。
        let result = WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbbb 倒数第39位+起三十五连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeiou 倒数第35位起，并列取最前。
        let result = WordbookEnglishLastQuinquatrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiouubbbb", "aeiouaeiouaeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 35 位起三十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
