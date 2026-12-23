//! 生词本英文单词末个十六连元音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishLastSexdecupleVowelPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // aeiouaeiouaeioua 倒数第16位起十六连元音；aeiouaeiouaeiouab、aeiouaeiouaeiouac 倒数第17位起；aeiouaeiouaeiouabc 倒数第18位起；aeiouaeiouaeiouabcd 倒数第19位起；aeiouaeiouaeiouabcdf 倒数第20位+起；bcdfg 无十六连元音；123 与空串无效。
        let result = WordbookEnglishLastSexdecupleVowelPositionDistribution(words: ["aeiouaeiouaeioua", "aeiouaeiouaeiouab", "aeiouaeiouaeiouac", "aeiouaeiouaeiouabc", "aeiouaeiouaeiouabcd", "aeiouaeiouaeiouabcdf", "bcdfg", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "倒数第 17 位起十六连元音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishLastSexdecupleVowelPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A 忽略连字符后 aeiouaeiouaeioua 倒数第16位起十六连元音；AEIOUAEIOUAEIOUA 大写同样倒数第16位起；bcdfg 无十六连元音。
        let result = WordbookEnglishLastSexdecupleVowelPositionDistribution(words: ["A-E-I-O-U-A-E-I-O-U-A-E-I-O-U-A", "AEIOUAEIOUAEIOUA", "bcdfg"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthBucketAndPeakTieUsesFirstBucket() {
        // aeiouaeiouaeiouabcdf 倒数第20位+起十六连元音；aeiouaeiouaeioua 倒数第16位起，并列取最前。
        let result = WordbookEnglishLastSexdecupleVowelPositionDistribution(words: ["aeiouaeiouaeiouabcdf", "aeiouaeiouaeioua"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "倒数第 16 位起十六连元音")
        XCTAssertTrue(result.reconciles)
    }
}
