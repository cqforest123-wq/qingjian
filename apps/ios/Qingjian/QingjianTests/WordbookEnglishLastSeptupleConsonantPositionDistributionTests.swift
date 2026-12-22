//! 生词本英文单词末个七连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // abcdfghjj 末个七连辅音 bcdfghj 倒数第7位起；abcdfghjjja、ebcdfghjja 倒数第8位起；aabcdfghjjjaa 倒数第9位起；abcdfghjjjaaa 倒数第10位起；abcdfghjjjaaaa 倒数第11位起；ababa 无七连辅音；123 与空串无效。
        let result = WordbookEnglishLastSeptupleConsonantPositionDistribution(words: ["abcdfghjj", "abcdfghjjja", "ebcdfghjja", "aabcdfghjjjaa", "abcdfghjjjaaa", "abcdfghjjjaaaa", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 8 位起七连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j 忽略连字符后 bcdfghj 倒数第7位起七连辅音；Skyxgzb 中 skyxgzb 七连辅音（y 按辅音计）倒数第7位起；aeiou 无七连辅音。
        let result = WordbookEnglishLastSeptupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j", "Skyxgzb", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEleventhFromEndAndPeakTieUsesFirstBucket() {
        // abcdfghjjjaaaa 倒数第11位起七连辅音；abcdfghjj 倒数第7位起，并列取最前。
        let result = WordbookEnglishLastSeptupleConsonantPositionDistribution(words: ["abcdfghjjjaaaa", "abcdfghjj"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 7 位起七连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
