//! 生词本英文单词末个七连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSeptupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouae 末个七连元音倒数第7位起；aeiouaeb、aeiouaec 倒数第8位起；aeiouaebb 倒数第9位起；aeiouaebbb 倒数第10位起；aeiouaebbbb 倒数第11位起；ababa 无七连元音；123 与空串无效。
        let result = WordbookEnglishLastSeptupleVowelPositionDistribution(words: ["aeiouae", "aeiouaeb", "aeiouaec", "aeiouaebb", "aeiouaebbb", "aeiouaebbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 8 位起七连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSeptupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o-u-a-e 忽略连字符后 aeiouae 倒数第7位起七连元音；queueiaeb 中 ueueiae 倒数第8位起七连元音；sky 无七连元音（y 按辅音计）。
        let result = WordbookEnglishLastSeptupleVowelPositionDistribution(words: ["A-e-i-o-u-a-e", "queueiaeb", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEleventhFromEndAndPeakTieUsesFirstBucket() {
        // aeiouaebbbb 倒数第11位起七连元音；aeiouae 倒数第7位起，并列取最前。
        let result = WordbookEnglishLastSeptupleVowelPositionDistribution(words: ["aeiouaebbbb", "aeiouae"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 7 位起七连元音")
        XCTAssertTrue(result.reconciles)
    }
}
