//! 生词本英文单词末个二十连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastVigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwxy 倒数第20位起二十连辅音；bcdfghjklmnpqrstvwxya、bcdfghjklmnpqrstvwxye 倒数第21位起；bcdfghjklmnpqrstvwxyae 倒数第22位起；bcdfghjklmnpqrstvwxyaea 倒数第23位起；bcdfghjklmnpqrstvwxyaeaa 倒数第24位+起；ababa 无二十连辅音；123 与空串无效。
        let result = WordbookEnglishLastVigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxy", "bcdfghjklmnpqrstvwxya", "bcdfghjklmnpqrstvwxye", "bcdfghjklmnpqrstvwxyae", "bcdfghjklmnpqrstvwxyaea", "bcdfghjklmnpqrstvwxyaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 21 位起二十连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastVigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y 忽略连字符后 bcdfghjklmnpqrstvwxy 倒数第20位起二十连辅音；BCDFGHJKLMNPQRSTVWXY 大写同样倒数第20位起；aeiou 无二十连辅音。
        let result = WordbookEnglishLastVigintupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y", "BCDFGHJKLMNPQRSTVWXY", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstvwxyaeaa 倒数第24位+起二十连辅音；bcdfghjklmnpqrstvwxy 倒数第20位起，并列取最前。
        let result = WordbookEnglishLastVigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxyaeaa", "bcdfghjklmnpqrstvwxy"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 20 位起二十连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
