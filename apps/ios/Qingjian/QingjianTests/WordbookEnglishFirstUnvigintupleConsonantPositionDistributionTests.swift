//! 生词本英文单词首个二十一连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstUnvigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwxyz 第1位起二十一连辅音；abcdfghjklmnpqrstvwxyz、ebcdfghjklmnpqrstvwxyz 第2位起；aebcdfghjklmnpqrstvwxyz 第3位起；aeabcdfghjklmnpqrstvwxyz 第4位起；aeaabcdfghjklmnpqrstvwxyz 第5位+起；ababa 无二十一连辅音；123 与空串无效。
        let result = WordbookEnglishFirstUnvigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxyz", "abcdfghjklmnpqrstvwxyz", "ebcdfghjklmnpqrstvwxyz", "aebcdfghjklmnpqrstvwxyz", "aeabcdfghjklmnpqrstvwxyz", "aeaabcdfghjklmnpqrstvwxyz", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十一连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstUnvigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z 忽略连字符后 bcdfghjklmnpqrstvwxyz 第1位起二十一连辅音；BCDFGHJKLMNPQRSTVWXYZ 大写同样第1位起；aeiou 无二十一连辅音。
        let result = WordbookEnglishFirstUnvigintupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z", "BCDFGHJKLMNPQRSTVWXYZ", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrstvwxyz 第5位+起二十一连辅音；bcdfghjklmnpqrstvwxyz 第1位起，并列取最前。
        let result = WordbookEnglishFirstUnvigintupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrstvwxyz", "bcdfghjklmnpqrstvwxyz"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十一连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
