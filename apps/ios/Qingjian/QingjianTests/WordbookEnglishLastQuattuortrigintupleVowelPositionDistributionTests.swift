//! 生词本英文单词末个三十四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuattuortrigintupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeio 倒数第34位起三十四连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeioub、aeiouaeiouaeiouaeiouaeiouaeiouaeiouc 倒数第35位起；aeiouaeiouaeiouaeiouaeiouaeiouaeioubb 倒数第36位起；aeiouaeiouaeiouaeiouaeiouaeiouaeioubbb 倒数第37位起；aeiouaeiouaeiouaeiouaeiouaeiouaeioubbbb 倒数第38位+起；ababa 无三十四连元音；123 与空串无效。
        let result = WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiouaeiouaeiouaeioub", "aeiouaeiouaeiouaeiouaeiouaeiouaeiouc", "aeiouaeiouaeiouaeiouaeiouaeiouaeioubb", "aeiouaeiouaeiouaeiouaeiouaeiouaeioubbb", "aeiouaeiouaeiouaeiouaeiouaeiouaeioubbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 35 位起三十四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeiouaeiouaeiouaeio 倒数第34位起三十四连元音；AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIO 大写同样倒数第34位起；bcdfg 无三十四连元音。
        let result = WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiouaeiouaeiouaeioubbbb 倒数第38位+起三十四连元音；aeiouaeiouaeiouaeiouaeiouaeiouaeio 倒数第34位起，并列取最前。
        let result = WordbookEnglishLastQuattuortrigintupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiouaeiouaeiouaeioubbbb", "aeiouaeiouaeiouaeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 34 位起三十四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
