//! 生词本英文元音辅音交替次数分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishAlternationDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testCountsAlternationsIntoFiveBuckets() {
        let samples: [(english: String, bucket: Int)] = [
            ("sky", 0), ("a", 0), ("cat", 2), ("apple", 2), ("education", 4),
        ]
        for sample in samples {
            let result = WordbookEnglishAlternationDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(result.rows[sample.bucket].count, 1, "\(sample.english) 应进入第 \(sample.bucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }

        let result = WordbookEnglishAlternationDistribution(entries: [
            entry("sky"), entry("a"), entry("cat"), entry("apple"), entry("education"),
        ])

        XCTAssertEqual(result.rows.map(\.name), ["0 次", "1 次", "2 次", "3 次", "4 次及以上"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 2, 0, 1])
        XCTAssertEqual(result.validCount, 5)
        XCTAssertTrue(result.reconciles)
    }

    func testIgnoresCasePunctuationDigitsAndSpaces() {
        let result = WordbookEnglishAlternationDistribution(entries: [entry("C-a t!2"), entry("A.E"), entry("Y")])

        XCTAssertEqual(result.rows.map(\.count), [2, 0, 1, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 200.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage, 100.0 / 3, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesAndDenominators() {
        let result = WordbookEnglishAlternationDistribution(entries: [entry(""), entry("123"), entry("!!!"), entry("cat")])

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
        let result = WordbookEnglishAlternationDistribution(entries: [])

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
