//! 生词本英文单词末个十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctodecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaei 倒数第18位起十八连元音；aeiouaeiouaeiouaeib、aeiouaeiouaeiouaeic 倒数第19位起；aeiouaeiouaeiouaeibc 倒数第20位起；aeiouaeiouaeiouaeibcb 倒数第21位起；aeiouaeiouaeiouaeibcbc 倒数第22位+起；bcdfg 无十八连元音；123 与空串无效。
        let result = WordbookEnglishLastOctodecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaei", "aeiouaeiouaeiouaeib", "aeiouaeiouaeiouaeic", "aeiouaeiouaeiouaeibc", "aeiouaeiouaeiouaeibcb", "aeiouaeiouaeiouaeibcbc", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 19 位起十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctodecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaei 倒数第18位起十八连元音；AEIOUAEIOUAEIOUAEI 大写同样倒数第18位起；bcdfg 无十八连元音。
        let result = WordbookEnglishLastOctodecupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouaeibcbc 倒数第22位+起十八连元音；aeiouaeiouaeiouaei 倒数第18位起，并列取最前。
        let result = WordbookEnglishLastOctodecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaeibcbc", "aeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 18 位起十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
