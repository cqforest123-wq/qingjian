//! 生词本英文单词首个四十二连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstDuoquadragintupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        let result = WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution(words: ["bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "abcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "ebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aebcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeibcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeiobcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "aeiou", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起四十二连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        let result = WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution(words: ["B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C-D-F-G-B-C", "BCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBCDFGBC", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        let result = WordbookEnglishFirstDuoquadragintupleConsonantPositionDistribution(words: ["aeiobcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc", "bcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbcdfgbc"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起四十二连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
