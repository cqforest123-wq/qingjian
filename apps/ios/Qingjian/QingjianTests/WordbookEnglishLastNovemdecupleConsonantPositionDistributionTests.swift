//! 生词本英文单词末个十九连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastNovemdecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwx 倒数第18位起十九连辅音；bcdfghjklmnpqrstvwxa、bcdfghjklmnpqrstvwxe 倒数第19位起；bcdfghjklmnpqrstvwxae 倒数第20位起；bcdfghjklmnpqrstvwxaea 倒数第21位起；bcdfghjklmnpqrstvwxaeaa 倒数第22位+起；ababa 无十九连辅音；123 与空串无效。
        let result = WordbookEnglishLastNovemdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwx", "bcdfghjklmnpqrstvwxa", "bcdfghjklmnpqrstvwxe", "bcdfghjklmnpqrstvwxae", "bcdfghjklmnpqrstvwxaea", "bcdfghjklmnpqrstvwxaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 20 位起十九连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastNovemdecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x 忽略连字符后 bcdfghjklmnpqrstvwx 倒数第18位起十九连辅音；BCDFGHJKLMNPQRSTVWX 大写同样倒数第18位起；aeiou 无十九连辅音。
        let result = WordbookEnglishLastNovemdecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x", "BCDFGHJKLMNPQRSTVWX", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstvwxaeaa 倒数第22位+起十九连辅音；bcdfghjklmnpqrstvwx 倒数第18位起，并列取最前。
        let result = WordbookEnglishLastNovemdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxaeaa", "bcdfghjklmnpqrstvwx"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 19 位起十九连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
