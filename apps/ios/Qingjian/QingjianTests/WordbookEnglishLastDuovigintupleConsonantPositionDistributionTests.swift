//! 生词本英文单词末个二十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastDuovigintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bbcdfghjklmnpqrstvwxyz 倒数第22位起二十二连辅音；bbcdfghjklmnpqrstvwxyza、bbcdfghjklmnpqrstvwxyze 倒数第23位起；bbcdfghjklmnpqrstvwxyzae 倒数第24位起；bbcdfghjklmnpqrstvwxyzaea 倒数第25位起；bbcdfghjklmnpqrstvwxyzaeaa 倒数第26位+起；ababa 无二十二连辅音；123 与空串无效。
        let result = WordbookEnglishLastDuovigintupleConsonantPositionDistribution(words: ["bbcdfghjklmnpqrstvwxyz", "bbcdfghjklmnpqrstvwxyza", "bbcdfghjklmnpqrstvwxyze", "bbcdfghjklmnpqrstvwxyzae", "bbcdfghjklmnpqrstvwxyzaea", "bbcdfghjklmnpqrstvwxyzaeaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 23 位起二十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastDuovigintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-B-C-D-F-G-H-J-K-L-M-N-P-Q-R-S-T-V-W-X-Y-Z 忽略连字符后 bbcdfghjklmnpqrstvwxyz 倒数第22位起二十二连辅音；BBCDFGHJKLMNPQRSTVWXYZ 大写同样倒数第22位起；aeiou 无二十二连辅音。
        let result = WordbookEnglishLastDuovigintupleConsonantPositionDistribution(words: ["B-B-C-D-F-G-H-J-K-L-M-N-P-Q-R-S-T-V-W-X-Y-Z", "BBCDFGHJKLMNPQRSTVWXYZ", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // bbcdfghjklmnpqrstvwxyzaeaa 倒数第26位+起二十二连辅音；bbcdfghjklmnpqrstvwxyz 倒数第22位起，并列取最前。
        let result = WordbookEnglishLastDuovigintupleConsonantPositionDistribution(words: ["bbcdfghjklmnpqrstvwxyzaeaa", "bbcdfghjklmnpqrstvwxyz"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 22 位起二十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
