//! 生词本英文单词首个十八连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctodecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeiouaei 第1位起十八连元音；baeiouaeiouaeiouaei、caeiouaeiouaeiouaei 第2位起；bcaeiouaeiouaeiouaei 第3位起；bcbaeiouaeiouaeiouaei 第4位起；bcbcaeiouaeiouaeiouaei 第5位+起；bcdfg 无十八连元音；123 与空串无效。
        let result = WordbookEnglishFirstOctodecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouaei", "baeiouaeiouaeiouaei", "caeiouaeiouaeiouaei", "bcaeiouaeiouaeiouaei", "bcbaeiouaeiouaeiouaei", "bcbcaeiouaeiouaeiouaei", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十八连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctodecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I 忽略连字符后 aeiouaeiouaeiouaei 第1位起十八连元音；AEIOUAEIOUAEIOUAEI 大写同样第1位起；bcdfg 无十八连元音。
        let result = WordbookEnglishFirstOctodecupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A-E-I", "AEIOUAEIOUAEIOUAEI", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcbcaeiouaeiouaeiouaei 第5位+起十八连元音；aeiouaeiouaeiouaei 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctodecupleVowelPositionDistribution(words: ["bcbcaeiouaeiouaeiouaei", "aeiouaeiouaeiouaei"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十八连元音")
        XCTAssertTrue(result.reconciles)
    }
}
