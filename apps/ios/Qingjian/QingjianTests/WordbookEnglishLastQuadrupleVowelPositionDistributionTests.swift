//! 生词本英文单词末个四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastQuadrupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeio 末个四连元音 aeio 倒数第4位起；aeiob、uaeiob 倒数第5位起；baeiobb 倒数第6位起；aeiobbb 倒数第7位起；aeiobbbb 倒数第8位起；ababa 无四连元音；123 与空串无效。
        let result = WordbookEnglishLastQuadrupleVowelPositionDistribution(words: ["aeio", "aeiob", "uaeiob", "baeiobb", "aeiobbb", "aeiobbbb", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 5 位起四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastQuadrupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o 忽略连字符后 aeio 倒数第4位起四连元音；queueing 中末个四连元音 ueei 倒数第6位起；sky 无四连元音（y 按辅音计）。
        let result = WordbookEnglishLastQuadrupleVowelPositionDistribution(words: ["A-e-i-o", "queueing", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 1, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testEighthFromEndAndPeakTieUsesFirstBucket() {
        // aeiobbbb 倒数第8位起四连元音；aeio 倒数第4位起，并列取最前。
        let result = WordbookEnglishLastQuadrupleVowelPositionDistribution(words: ["aeiobbbb", "aeio"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 4 位起四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
