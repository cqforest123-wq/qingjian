//! 生词本英文单词首个十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstOctodecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvw 第1位起十八连辅音；abcdfghjklmnpqrstvw、ebcdfghjklmnpqrstvw 第2位起；aebcdfghjklmnpqrstvw 第3位起；aeabcdfghjklmnpqrstvw 第4位起；aeaabcdfghjklmnpqrstvw 第5位+起；ababa 无十八连辅音；123 与空串无效。
        let result = WordbookEnglishFirstOctodecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvw", "abcdfghjklmnpqrstvw", "ebcdfghjklmnpqrstvw", "aebcdfghjklmnpqrstvw", "aeabcdfghjklmnpqrstvw", "aeaabcdfghjklmnpqrstvw", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstOctodecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w 忽略连字符后 bcdfghjklmnpqrstvw 第1位起十八连辅音；BCDFGHJKLMNPQRSTVW 大写同样第1位起；aeiou 无十八连辅音。
        let result = WordbookEnglishFirstOctodecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w", "BCDFGHJKLMNPQRSTVW", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrstvw 第5位+起十八连辅音；bcdfghjklmnpqrstvw 第1位起，并列取最前。
        let result = WordbookEnglishFirstOctodecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrstvw", "bcdfghjklmnpqrstvw"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
