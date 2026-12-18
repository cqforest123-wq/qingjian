//! 生词本英文词组构成分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishPhraseCompositionDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsWordsPhrasesAndHyphenatedWords() {
        let result = WordbookEnglishPhraseCompositionDistribution(entries: [
            entry("word"), entry("two words"), entry("three word phrase"),
            entry("four word phrase here"), entry("many more than four words"), entry("well-known")
        ])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 2])
        XCTAssertEqual(result.total, 6)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testExtraSpacesDoNotCreateWords() {
        let result = WordbookEnglishPhraseCompositionDistribution(entries: [entry("  two   words  ")])
        XCTAssertEqual(result.rows.map(\.count), [0, 1, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyAndNoLetterEnglishAreAnomalies() {
        let result = WordbookEnglishPhraseCompositionDistribution(entries: [entry(""), entry(" 123!? 中文 "), entry("word")])
        XCTAssertEqual(result.anomalyCount, 2)
        XCTAssertEqual(result.anomalyPercentage, 200.0 / 3.0, accuracy: 0.0001)
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3.0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistributionHasZeroPercentagesAndReconciles() {
        let result = WordbookEnglishPhraseCompositionDistribution(entries: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertEqual(result.rows.map(\.percentage), [0, 0, 0, 0])
        XCTAssertEqual(result.anomalyPercentage, 0)
        XCTAssertTrue(result.reconciles)
    }
}
