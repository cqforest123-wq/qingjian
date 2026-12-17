//! 生词本词性分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookPOSDistributionTests: XCTestCase {
    private func entry(_ pos: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "词\(pos)", english: "word\(pos)", ipa: "",
                                     pos: pos, savedAt: Date())
    }

    func testEmptyDistribution() {
        let distribution = WordbookPOSDistribution(entries: [])
        XCTAssertEqual(distribution.total, 0)
        XCTAssertTrue(distribution.rows.isEmpty)
        XCTAssertTrue(distribution.reconciles)
    }

    func testEmptyAndUnknownValuesAreUnannotated() {
        let distribution = WordbookPOSDistribution(entries: [entry(""), entry("  "), entry("xyz")])
        XCTAssertEqual(distribution.rows.map(\.name), ["未标注"])
        XCTAssertEqual(distribution.rows[0].count, 3)
        XCTAssertEqual(distribution.rows[0].percentage, 100)
        XCTAssertTrue(distribution.reconciles)
    }

    func testEachEntryHasOneStoredPartOfSpeech() {
        let distribution = WordbookPOSDistribution(entries: [entry("n."), entry("v."), entry("n.")])
        XCTAssertEqual(distribution.rows.map(\.name), ["n.", "v."])
        XCTAssertEqual(distribution.rows.map(\.count), [2, 1])
        XCTAssertTrue(distribution.reconciles)
    }

    func testTiesSortByNameAndCountsReconcile() {
        let distribution = WordbookPOSDistribution(entries: [entry("v."), entry("n."), entry("adj."),
                                                               entry("未识别")])
        XCTAssertEqual(distribution.rows.map(\.name), ["adj.", "n.", "v.", "未标注"])
        XCTAssertEqual(distribution.rows.reduce(0) { $0 + $1.count }, distribution.total)
        XCTAssertTrue(distribution.reconciles)
    }
}
