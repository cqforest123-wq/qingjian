//! 生词本英文单词首个二十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuovigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrstvwxyzb 第1位起二十二连辅音；abcdfghjklmnpqrstvwxyzb、ebcdfghjklmnpqrstvwxyzb 第2位起；aebcdfghjklmnpqrstvwxyzb 第3位起；aeabcdfghjklmnpqrstvwxyzb 第4位起；aeaabcdfghjklmnpqrstvwxyzb 第5位+起；ababa 无二十二连辅音；123 与空串无效。
        let result = WordbookEnglishFirstDuovigintupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstvwxyzb", "abcdfghjklmnpqrstvwxyzb", "ebcdfghjklmnpqrstvwxyzb", "aebcdfghjklmnpqrstvwxyzb", "aeabcdfghjklmnpqrstvwxyzb", "aeaabcdfghjklmnpqrstvwxyzb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起二十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuovigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z-b 忽略连字符后 bcdfghjklmnpqrstvwxyzb 第1位起二十二连辅音；BCDFGHJKLMNPQRSTVWXYZB 大写同样第1位起；aeiou 无二十二连辅音。
        let result = WordbookEnglishFirstDuovigintupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t-v-w-x-y-z-b", "BCDFGHJKLMNPQRSTVWXYZB", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrstvwxyzb 第5位+起二十二连辅音；bcdfghjklmnpqrstvwxyzb 第1位起，并列取最前。
        let result = WordbookEnglishFirstDuovigintupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrstvwxyzb", "bcdfghjklmnpqrstvwxyzb"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起二十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
