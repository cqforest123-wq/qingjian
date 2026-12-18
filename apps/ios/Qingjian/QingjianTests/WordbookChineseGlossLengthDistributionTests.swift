//! 生词本中文释义长度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookChineseGlossLengthDistributionTests: XCTestCase {
    private func entry(_ chinese: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: chinese, english: "word", ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketBoundariesCountOnlyBasicCJKUnifiedIdeographs() {
        let result = WordbookChineseGlossLengthDistribution(entries: [
            entry("甲乙"), entry("甲乙丙"), entry("甲乙丙丁"), entry("甲乙丙丁戊"),
            entry("甲乙丙丁戊己"), entry("甲乙丙丁戊己庚"), entry("甲乙丙丁戊己庚辛壬癸"),
            entry("甲乙丙丁戊己庚辛壬癸子"), entry("「甲」乙 1A"), entry("㐀")
        ])
        XCTAssertEqual(result.rows.map(\.count), [2, 2, 2, 2, 1])
        XCTAssertEqual(result.anomalyCount, 1)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyOrNoHanGlossesAreAnomalies() {
        let result = WordbookChineseGlossLengthDistribution(entries: [entry(""), entry(" 123abc!? "), entry("A汉!")])
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.rows[0].count, 1)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testPercentagesUseAllEntriesIncludingAnomalies() {
        let result = WordbookChineseGlossLengthDistribution(entries: [entry("汉"), entry("中文释义"), entry("?")])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows.reduce(result.anomalyPercentage) { $0 + $1.percentage }, 100, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasNoRowsAndReconciles() {
        let result = WordbookChineseGlossLengthDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
