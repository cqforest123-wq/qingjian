//! 生词本英文单词末个十六连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexdecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrst 倒数第16位起十六连辅音；bcdfghjklmnpqrsta、bcdfghjklmnpqrste 倒数第17位起；bcdfghjklmnpqrstae 倒数第18位起；bcdfghjklmnpqrstaea 倒数第19位起；bcdfghjklmnpqrstaeae 倒数第20位起；ababa 无十六连辅音；123 与空串无效。
        let result = WordbookEnglishLastSexdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrst", "bcdfghjklmnpqrsta", "bcdfghjklmnpqrste", "bcdfghjklmnpqrstae", "bcdfghjklmnpqrstaea", "bcdfghjklmnpqrstaeae", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 17 位起十六连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexdecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t 忽略连字符后 bcdfghjklmnpqrst 倒数第16位起十六连辅音；Skyxgzbklmnpqrst 中 skyxgzbklmnpqrst 十六连辅音（y 按辅音计）倒数第16位起；aeiou 无十六连辅音。
        let result = WordbookEnglishLastSexdecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s-t", "Skyxgzbklmnpqrst", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTwentiethPositionAndPeakTieUsesFirstBucket() {
        // bcdfghjklmnpqrstaeae 倒数第20位起十六连辅音；bcdfghjklmnpqrst 倒数第16位起，并列取最前。
        let result = WordbookEnglishLastSexdecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrstaeae", "bcdfghjklmnpqrst"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 16 位起十六连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
