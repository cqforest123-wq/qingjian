//! 生词本英文最长单词长度分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLongestWordDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testBucketBoundariesAndLongestWord() {
        let samples: [(english: String, bucket: Int)] = [
            ("cat", 0), ("bird", 1), ("rabbit", 1), ("octopus", 2), ("elephant", 2),
            ("butterfly", 2), ("watermelon", 3), ("a supercalifragilistic", 3),
        ]

        for sample in samples {
            let result = WordbookEnglishLongestWordDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }

        let result = WordbookEnglishLongestWordDistribution(entries: [entry("cat supercalifragilistic"), entry("a")])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 1])
        XCTAssertTrue(result.reconciles)
    }

    func testLettersAreCaseInsensitiveAndNonLettersSeparateWords() {
        let result = WordbookEnglishLongestWordDistribution(entries: [
            entry("AB-CD"), entry("ab12cdef"), entry("one.two"), entry("a b c"),
        ])

        XCTAssertEqual(result.rows.map(\.count), [3, 1, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 25, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishLongestWordDistribution(entries: [
            entry(""), entry("123"), entry("!!!"), entry("cat"), entry("watermelon"),
        ])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[3].percentage, 50, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishLongestWordDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        for row in result.rows {
            XCTAssertEqual(row.percentage, 0, accuracy: 0.0001)
        }
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
