//! 生词本英文单词首个三十五连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuinquatrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeiou 第1位起三十五连元音；baeiouaeiouaeiouaeiouaeiouaeiouaeiou、caeiouaeiouaeiouaeiouaeiouaeiouaeiou 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeiouaeiou 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou 第5位+起；ababa 无三十五连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeiou", "baeiouaeiouaeiouaeiouaeiouaeiouaeiou", "caeiouaeiouaeiouaeiouaeiouaeiouaeiou", "bbaeiouaeiouaeiouaeiouaeiouaeiouaeiou", "bbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou", "bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十五连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaeiou 第1位起三十五连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOU 大写同样第1位起；bcdfg 无三十五连元音。
        let result = WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou 第5位+起三十五连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuinquatrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十五连元音")
        XCTAssertTrue(result.reconciles)
    }
}
