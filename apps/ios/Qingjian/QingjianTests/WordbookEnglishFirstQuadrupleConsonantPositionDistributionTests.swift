//! 生词本英文单词首个四连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuadrupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfa 第1位起四连辅音（bcdf）；abcdf、ebcdf 第2位起；aabcdf 第3位起；aeabcdf 第4位起；aeaabcdf 第5位起；ababa 无四连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuadrupleConsonantPositionDistribution(words: ["bcdfa", "abcdf", "ebcdf", "aabcdf", "aeabcdf", "aeaabcdf", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起四连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuadrupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f 忽略连字符后 bcdf 第1位起四连辅音；Skyx 中 skyx 四连辅音（y 按辅音计）第1位起；aeiou 无四连辅音。
        let result = WordbookEnglishFirstQuadrupleConsonantPositionDistribution(words: ["B-c-d-f", "Skyx", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdf 第5位起四连辅音；bcdfa 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuadrupleConsonantPositionDistribution(words: ["aeaabcdf", "bcdfa"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起四连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
