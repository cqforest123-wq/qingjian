//! 生词本英文单词末个十八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctodecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvw 倒数第18位起十八连辅音；bcdfghjklmnpqrstvwa、bcdfghjklmnpqrstvwe 倒数第19位起；bcdfghjklmnpqrstvwae 倒数第20位起；bcdfghjklmnpqrstvwaea 倒数第21位起；bcdfghjklmnpqrstvwaeaa 倒数第22位+起；ababa 无十八连辅音；123 与空串无效。
        let result = WordbookEnglishLastOctodecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvw", "bcdfghjklmnpqrstvwa", "bcdfghjklmnpqrstvwe", "bcdfghjklmnpqrstvwae", "bcdfghjklmnpqrstvwaea", "bcdfghjklmnpqrstvwaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 19 位起十八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctodecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w 忽略连字符后 bcdfghjklmnpqrstvw 倒数第18位起十八连辅音；BCDFGHJKLMNPQRSTVW 大写同样倒数第18位起；aeiou 无十八连辅音。
        let result = WordbookEnglishLastOctodecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w", "BCDFGHJKLMNPQRSTVW", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstvwaeaa 倒数第22位+起十八连辅音；bcdfghjklmnpqrstvw 倒数第18位起，并列取最前。
        let result = WordbookEnglishLastOctodecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwaeaa", "bcdfghjklmnpqrstvw"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 18 位起十八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
