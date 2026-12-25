//! 生词本英文单词首个三十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuattuortrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeio 第1位起三十四连元音；baeiouaeiouaeiouaeiouaeiouaeiouaeio、caeiouaeiouaeiouaeiouaeiouaeiouaeio 第2位起；bbaeiouaeiouaeiouaeiouaeiouaeiouaeio 第3位起；bbbaeiouaeiouaeiouaeiouaeiouaeiouaeio 第4位起；bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeio 第5位+起；ababa 无三十四连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeio", "baeiouaeiouaeiouaeiouaeiouaeiouaeio", "caeiouaeiouaeiouaeiouaeiouaeiouaeio", "bbaeiouaeiouaeiouaeiouaeiouaeiouaeio", "bbbaeiouaeiouaeiouaeiouaeiouaeiouaeio", "bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeio", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起三十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaeio 第1位起三十四连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIO 大写同样第1位起；bcdfg 无三十四连元音。
        let result = WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeio 第5位+起三十四连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeio 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuattuortrigintupleVowelPositionDistribution(words: ["bbbbaeiouaeiouaeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起三十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
