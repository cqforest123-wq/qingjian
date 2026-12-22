//! 生词本英文单词末个八连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastOctupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjk 末个八连辅音 bcdfghjk 倒数第8位起；abcdfghjka、ebcdfghjka 倒数第9位起；abcdfghjkaa 倒数第10位起；abcdfghjkaaa 倒数第11位起；abcdfghjkaaaa 倒数第12位起；ababa 无八连辅音；123 与空串无效。
        let result = WordbookEnglishLastOctupleConsonantPositionDistribution(words: ["abcdfghjk", "abcdfghjka", "ebcdfghjka", "abcdfghjkaa", "abcdfghjkaaa", "abcdfghjkaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 9 位起八连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastOctupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k 忽略连字符后 bcdfghjk 倒数第8位起八连辅音；Skyxgzbk 中 skyxgzbk 八连辅音（y 按辅音计）倒数第8位起；aeiou 无八连辅音。
        let result = WordbookEnglishLastOctupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k", "Skyxgzbk", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testTwelfthFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjkaaaa 倒数第12位起八连辅音；abcdfghjk 倒数第8位起，并列取最前。
        let result = WordbookEnglishLastOctupleConsonantPositionDistribution(words: ["abcdfghjkaaaa", "abcdfghjk"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 8 位起八连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
