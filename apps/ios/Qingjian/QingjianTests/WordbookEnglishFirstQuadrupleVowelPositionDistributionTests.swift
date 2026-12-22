//! 生词本英文单词首个四连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuadrupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiob 第1位起四连元音（aeio）；baeio、caeio 第2位起；bbaeio 第3位起；bbbaeio 第4位起；bbbbaeio 第5位起；ababa 无四连元音；123 与空串无效。
        let result = WordbookEnglishFirstQuadrupleVowelPositionDistribution(words: ["aeiob", "baeio", "caeio", "bbaeio", "bbbaeio", "bbbbaeio", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起四连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuadrupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-e-i-o 忽略连字符后 aeio 第1位起四连元音；queueing 中 ueue 第2位起；sky 无四连元音（y 按辅音计）。
        let result = WordbookEnglishFirstQuadrupleVowelPositionDistribution(words: ["A-e-i-o", "queueing", "sky"])
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // bbbbaeio 第5位起四连元音；aeiob 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuadrupleVowelPositionDistribution(words: ["bbbbaeio", "aeiob"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起四连元音")
        XCTAssertTrue(result.reconciles)
    }
}
