//! 生词本英文单词长度四分位距分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishIQRWordLengthDistributionTests: XCTestCase {
    private func entry(_ english: String) -> QingjianEngine.WordbookEntry {
        QingjianEngine.WordbookEntry(chinese: "释义", english: english, ipa: "", pos: "n.", savedAt: Date())
    }

    func testTukeyHingesForRequestedSamples() {
        let samples: [(english: String, expectedBucket: Int, expectedIQR: Double)] = [
            ("hello", 0, 0),
            ("a bb", 1, 1),
            ("the cat sat", 0, 0),
            ("a bb ccc dddd", 2, 2),
            ("a bbbbb", 4, 4),
        ]

        for sample in samples {
            let result = WordbookEnglishIQRWordLengthDistribution(entries: [entry(sample.english)])
            XCTAssertEqual(WordbookEnglishIQRWordLengthDistribution.interquartileRange(in: sample.english),
                           sample.expectedIQR, "\(sample.english) 的 Tukey 四分位距计算应正确")
            XCTAssertEqual(result.rows[sample.expectedBucket].count, 1,
                           "\(sample.english) 的 IQR 应为 \(sample.expectedIQR)，进入第 \(sample.expectedBucket) 桶")
            XCTAssertEqual(result.validCount, 1)
            XCTAssertTrue(result.reconciles)
        }
    }

    func testOddWordCountExcludesOverallMedianFromBothHalves() {
        let result = WordbookEnglishIQRWordLengthDistribution(entries: [entry("a bb ccc dddd eeeee")])

        XCTAssertEqual(result.rows[3].count, 1) // 下半部 [1, 2]，上半部 [4, 5]，IQR = 3。
        XCTAssertTrue(result.reconciles)
    }

    func testAnomaliesPercentagesAndEmptyDistribution() {
        XCTAssertNil(WordbookEnglishIQRWordLengthDistribution.interquartileRange(in: ""))
        XCTAssertNil(WordbookEnglishIQRWordLengthDistribution.interquartileRange(in: "123 !!"))
        XCTAssertNil(WordbookEnglishIQRWordLengthDistribution.interquartileRange(in: "!!!"))
        let result = WordbookEnglishIQRWordLengthDistribution(entries: [
            entry(""), entry("123 !!"), entry("!!!"), entry("hello"), entry("a bb"),
        ])

        XCTAssertEqual(result.total, 5)
        XCTAssertEqual(result.validCount, 2)
        XCTAssertEqual(result.anomalyCount, 3)
        XCTAssertEqual(result.rows.map(\.count), [1, 1, 0, 0, 0])
        XCTAssertEqual(result.rows[0].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.rows[1].percentage, 50, accuracy: 0.0001)
        XCTAssertEqual(result.anomalyPercentage, 60, accuracy: 0.0001)
        XCTAssertTrue(result.reconciles)

        let empty = WordbookEnglishIQRWordLengthDistribution(entries: [])
        XCTAssertEqual(empty.total, 0)
        XCTAssertEqual(empty.validCount, 0)
        XCTAssertEqual(empty.anomalyCount, 0)
        XCTAssertEqual(empty.rows.map(\.percentage), [0, 0, 0, 0, 0])
        XCTAssertEqual(empty.anomalyPercentage, 0)
        XCTAssertTrue(empty.reconciles)
    }
}
