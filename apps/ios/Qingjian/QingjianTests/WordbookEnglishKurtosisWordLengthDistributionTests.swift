//! 生词本英文单词长度峰度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishKurtosisWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testNormalSamplesMatchHandCalculatedExcessKurtosis() {
        // 长度 [1, 1, 1, 5]：m2=3，m4=21，超额峰度=21/9−3=−2/3。
        XCTAssertEqual(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "a a a abcde") ?? .nan, -2.0 / 3.0, accuracy: 0.0001)
        // 长度 [1, 1, 5, 5]：m2=4，m4=16，超额峰度=16/16−3=−2。
        XCTAssertEqual(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "a a abcde abcde") ?? .nan, -2, accuracy: 0.0001)
        // 长度 [1, 1, 1, 1, 5]：m2=64/25，m4=13312/625，峰度比=13/4，超额峰度=1/4。
        XCTAssertEqual(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "a a a a abcde") ?? .nan, 0.25, accuracy: 0.0001)
    }

    func testEmptySingleWordAndZeroVarianceAreUnknown() {
        XCTAssertNil(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: ""))
        XCTAssertNil(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "hello"))
        XCTAssertNil(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "aa bb cc"))
        XCTAssertNil(WordbookEnglishKurtosisWordLengthDistribution.excessKurtosis(in: "中文 123"))
    }

    func testAnomaliesStayInSeparateColumnAndReconcile() {
        let result = WordbookEnglishKurtosisWordLengthDistribution(entries: [
            entry("a a a abcde"), entry("a a abcde abcde"), entry("a a a a abcde"),
            entry(""), entry("hello"), entry("aa bb cc"), entry("123 !"),
        ])
        XCTAssertEqual(result.total, 7)
        XCTAssertEqual(result.validCount, 3)
        XCTAssertEqual(result.anomalyCount, 4)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 0, 0])
        for percentage in result.rows.prefix(3).map(\.percentage) { XCTAssertEqual(percentage, 100.0 / 3.0, accuracy: 0.0001) }
        XCTAssertEqual(result.rows.suffix(2).map(\.percentage), [0, 0])
        XCTAssertEqual(result.anomalyPercentage, 400.0 / 7.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionReconciles() {
        let result = WordbookEnglishKurtosisWordLengthDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }
}
