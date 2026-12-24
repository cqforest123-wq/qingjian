//! 生词本英文单词首个三十二连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuotrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouae 第1位起三十二连元音；baeiouaeiouaeiouaeiouaeiouaeiouae、caeiouaeiouaeiouaeiouaeiouaeiouae 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeiouae 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeiouae 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeiouae 第5位+起；ababa 无三十二连元音；123 与空串无效。
        let result = WordbookEnglishFirstDuotrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouae", "baeiouaeiouaeiouaeiouaeiouaeiouae", "caeiouaeiouaeiouaeiouaeiouaeiouae", "bbaeiouaeiouaeiouaeiouaeiouaeiouae", "bbbaeiouaeiouaeiouaeiouaeiouaeiouae", "bbbbaeiouaeiouaeiouaeiouaeiouaeiouae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十二连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuotrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouae 第1位起三十二连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAE 大写同样第1位起；bcdfg 无三十二连元音。
        let result = WordbookEnglishFirstDuotrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAE", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeiouae 第5位+起三十二连元音；aeiouaeiouaeiouaeiouaeiouaeiouae 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuotrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeiouae", "aeiouaeiouaeiouaeiouaeiouaeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十二连元音")
        XCTAssertTrue(result.reconciles)
    }
}
