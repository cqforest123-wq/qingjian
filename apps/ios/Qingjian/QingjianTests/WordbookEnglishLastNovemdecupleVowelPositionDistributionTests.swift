//! 生词本英文单词末个十九连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemdecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaeio 倒数第19位起十九连元音；aeiouaeiouaeiouaeiob、aeiouaeiouaeiouaeioc 倒数第20位起；aeiouaeiouaeiouaeiobc 倒数第21位起；aeiouaeiouaeiouaeiobcb 倒数第22位起；aeiouaeiouaeiouaeiobcbc 倒数第23位+起；bcdfg 无十九连元音；123 与空串无效。
        let result = WordbookEnglishLastNovemdecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeio", "aeiouaeiouaeiouaeiob", "aeiouaeiouaeiouaeioc", "aeiouaeiouaeiouaeiobc", "aeiouaeiouaeiouaeiobcb", "aeiouaeiouaeiouaeiobcbc", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 20 位起十九连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemdecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O 忽略连字符后 aeiouaeiouaeiouaeio 倒数第19位起十九连元音；AEIOUAEIOUAEIOUAEIO 大写同样倒数第19位起；bcdfg 无十九连元音。
        let result = WordbookEnglishLastNovemdecupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I-O", "AEIOUAEIOUAEIOUAEIO", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeiobcbc 倒数第23位+起十九连元音；aeiouaeiouaeiouaeio 倒数第19位起，并列取最前。
        let result = WordbookEnglishLastNovemdecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeiobcbc", "aeiouaeiouaeiouaeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 19 位起十九连元音")
        XCTAssertTrue(result.reconciles)
    }
}
