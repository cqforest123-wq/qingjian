//! 生词本英文单词字母重复峰值分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLetterRepeatPeakDistributionTests: XCTestCase {
    func testBucketsPeakRepeatCounts() {
        let result = WordbookEnglishLetterRepeatPeakDistribution(
            words: ["cat", "letter", "banana", "bookkeeper", "aaaaa"]
        )

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 2, 1])
        XCTAssertEqual(result.rows[0].percentage ?? -1, 20, accuracy: 0.0001)
        XCTAssertEqual(result.rows[2].percentage ?? -1, 40, accuracy: 0.0001)
        XCTAssertEqual(result.peakLabel, "峰值 3")
        XCTAssertTrue(result.reconciles)
    }

    func testCountsAsciiLettersCaseInsensitivelyAndIgnoresOtherCharacters() {
        let result = WordbookEnglishLetterRepeatPeakDistribution(words: ["AaA", "aA!b", "bA"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testWordsWithoutAsciiLettersAreInvalid() {
        let result = WordbookEnglishLetterRepeatPeakDistribution(words: ["123", "中文", "", "A"])

        XCTAssertEqual(result.invalidCount, 3)
        XCTAssertEqual(result.invalidPercentage ?? -1, 75, accuracy: 0.0001)
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0])
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyWordbookHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLetterRepeatPeakDistribution(words: [])

        XCTAssertEqual(result.total, 0)
        XCTAssertEqual(result.rows.map(\.count), [0, 0, 0, 0])
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testPeakTieChoosesSmallerBucket() {
        let result = WordbookEnglishLetterRepeatPeakDistribution(words: ["a", "bb", "ccc", "dddd"])

        XCTAssertEqual(result.rows.map(\.count), [1, 1, 1, 1])
        XCTAssertEqual(result.peakLabel, "峰值 1")
        XCTAssertTrue(result.reconciles)
    }
}
