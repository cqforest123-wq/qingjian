//! 生词本英文单词首个三十连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstTrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiou 第1位起三十连元音；baeiouaeiouaeiouaeiouaeiouaeiou、caeiouaeiouaeiouaeiouaeiouaeiou 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeiou 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeiou 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeiou 第5位+起；ababa 无三十连元音；123 与空串无效。
        let result = WordbookEnglishFirstTrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiou", "baeiouaeiouaeiouaeiouaeiouaeiou", "caeiouaeiouaeiouaeiouaeiouaeiou", "bbaeiouaeiouaeiouaeiouaeiouaeiou", "bbbaeiouaeiouaeiouaeiouaeiouaeiou", "bbbbaeiouaeiouaeiouaeiouaeiouaeiou", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstTrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiou 第1位起三十连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOU 大写同样第1位起；bcdfg 无三十连元音。
        let result = WordbookEnglishFirstTrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOU", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeiou 第5位+起三十连元音；aeiouaeiouaeiouaeiouaeiouaeiou 第1位起，并列取最前。
        let result = WordbookEnglishFirstTrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeiou", "aeiouaeiouaeiouaeiouaeiouaeiou"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十连元音")
        XCTAssertTrue(result.reconciles)
    }
}
