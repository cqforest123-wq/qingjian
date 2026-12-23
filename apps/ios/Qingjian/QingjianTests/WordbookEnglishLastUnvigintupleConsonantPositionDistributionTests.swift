//! 生词本英文单词末个二十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastUnvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwxyz 倒数第21位起二十一连辅音；bcdfghjklmnpqrstvwxyza、bcdfghjklmnpqrstvwxyze 倒数第22位起；bcdfghjklmnpqrstvwxyzae 倒数第23位起；bcdfghjklmnpqrstvwxyzaea 倒数第24位起；bcdfghjklmnpqrstvwxyzaeaa 倒数第25位+起；ababa 无二十一连辅音；123 与空串无效。
        let result = WordbookEnglishLastUnvigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxyz", "bcdfghjklmnpqrstvwxyza", "bcdfghjklmnpqrstvwxyze", "bcdfghjklmnpqrstvwxyzae", "bcdfghjklmnpqrstvwxyzaea", "bcdfghjklmnpqrstvwxyzaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 22 位起二十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastUnvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z 忽略连字符后 bcdfghjklmnpqrstvwxyz 倒数第21位起二十一连辅音；BCDFGHJKLMNPQRSTVWXYZ 大写同样倒数第21位起；aeiou 无二十一连辅音。
        let result = WordbookEnglishLastUnvigintupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z", "BCDFGHJKLMNPQRSTVWXYZ", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstvwxyzaeaa 倒数第25位+起二十一连辅音；bcdfghjklmnpqrstvwxyz 倒数第21位起，并列取最前。
        let result = WordbookEnglishLastUnvigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxyzaeaa", "bcdfghjklmnpqrstvwxyz"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 21 位起二十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
