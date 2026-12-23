//! 生词本英文单词首个十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstNovemdecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwx 第1位起十九连辅音；abcdfghjklmnpqrstvwx、ebcdfghjklmnpqrstvwx 第2位起；aebcdfghjklmnpqrstvwx 第3位起；aeabcdfghjklmnpqrstvwx 第4位起；aeaabcdfghjklmnpqrstvwx 第5位+起；ababa 无十九连辅音；123 与空串无效。
        let result = WordbookEnglishFirstNovemdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwx", "abcdfghjklmnpqrstvwx", "ebcdfghjklmnpqrstvwx", "aebcdfghjklmnpqrstvwx", "aeabcdfghjklmnpqrstvwx", "aeaabcdfghjklmnpqrstvwx", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstNovemdecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x 忽略连字符后 bcdfghjklmnpqrstvwx 第1位起十九连辅音；BCDFGHJKLMNPQRSTVWX 大写同样第1位起；aeiou 无十九连辅音。
        let result = WordbookEnglishFirstNovemdecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x", "BCDFGHJKLMNPQRSTVWX", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrstvwx 第5位+起十九连辅音；bcdfghjklmnpqrstvwx 第1位起，并列取最前。
        let result = WordbookEnglishFirstNovemdecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrstvwx", "bcdfghjklmnpqrstvwx"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
