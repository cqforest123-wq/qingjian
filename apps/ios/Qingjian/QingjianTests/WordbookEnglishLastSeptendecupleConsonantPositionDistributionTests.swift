//! 生词本英文单词末个十七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptendecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstv 倒数第17位起十七连辅音；bcdfghjklmnpqrstva、bcdfghjklmnpqrstve 倒数第18位起；bcdfghjklmnpqrstvae 倒数第19位起；bcdfghjklmnpqrstvaea 倒数第20位起；bcdfghjklmnpqrstvaeaa 倒数第21位+起；ababa 无十七连辅音；123 与空串无效。
        let result = WordbookEnglishLastSeptendecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstv", "bcdfghjklmnpqrstva", "bcdfghjklmnpqrstve", "bcdfghjklmnpqrstvae", "bcdfghjklmnpqrstvaea", "bcdfghjklmnpqrstvaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 18 位起十七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptendecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v 忽略连字符后 bcdfghjklmnpqrstv 倒数第17位起十七连辅音；BCDFGHJKLMNPQRSTV 大写同样倒数第17位起；aeiou 无十七连辅音。
        let result = WordbookEnglishLastSeptendecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v", "BCDFGHJKLMNPQRSTV", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstvaeaa 倒数第21位+起十七连辅音；bcdfghjklmnpqrstv 倒数第17位起，并列取最前。
        let result = WordbookEnglishLastSeptendecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvaeaa", "bcdfghjklmnpqrstv"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 17 位起十七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
