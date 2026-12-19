//! 生词本英文辅音个数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishConsonantCountDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsConsonantsIntoFiveBuckets() {
        let samples: [(english: String, bucket: Int)] = [
            ("a", 0), ("cat", 2), ("sky", 3), ("rhythm", 4), ("aeiou", 0),
        ]
        for sample in samples {
            let result = WordbookEnglishConsonantCountDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }

        let result = WordbookEnglishConsonantCountDistribution(entries: [
            entry("a"), entry("cat"), entry("sky"), entry("rhythm"), entry("aeiou"),
        ])

        XCTAssertEqual(result.rows.map(\.name), ["无辅音", "1 个辅音", "2 个辅音", "3 个辅音", "4 个及以上辅音"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 1, 1, 1])
        XCTAssertEqual(result.validCount, 5)
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCasePunctuationAndDigits() {
        let result = WordbookEnglishConsonantCountDistribution(entries: [entry("A!e-IOU 123"), entry("Y"), entry("RhYthm")])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 1])
        XCTAssertEqual(result.rows[0].percentage, 100.0 / 3, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishConsonantCountDistribution(entries: [entry(""), entry("123"), entry("!!!"), entry("cat")])

        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.validCount, 1)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.anomalyPercentage, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 1, 0, 0])
        for (index, percentage) in [0.0, 0.0, 100.0, 0.0, 0.0].enumerated() {
            XCTAssertEqual(result.rows[index].percentage, percentage, accuracy: 0.0001)
        }
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyDistribution() {
        let result = WordbookEnglishConsonantCountDistribution(entries: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.validCount, 0)
        XCTAssertEqual(result.anomalyCount, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0, 0])
        for row in result.rows {
            XCTAssertEqual(row.percentage, 0, accuracy: 0.0001)
        }
        XCTAssertEqual(result.anomalyPercentage, 0, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }
}
