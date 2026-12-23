//! 生词本英文单词首个十五连辅音位置分布的纯逻辑测试。
import XCTest
@testable import Qingjian

final class WordbookEnglishFirstQuindecupleConsonantPositionDistributionTests: XCTestCase {
    func testHandCalculatedSample() {
        // bcdfghjklmnpqrssa 第1位起十五连辅音（bcdfghjklmnpqrs）；abcdfghjklmnpqrss、ebcdfghjklmnpqrss 第2位起；aabcdfghjklmnpqrsss 第3位起；aeabcdfghjklmnpqrsss 第4位起；aeaabcdfghjklmnpqrssss 第5位起；ababa 无十五连辅音；123 与空串无效。
        let result = WordbookEnglishFirstQuindecupleConsonantPositionDistribution(words: ["bcdfghjklmnpqrssa", "abcdfghjklmnpqrss", "ebcdfghjklmnpqrss", "aabcdfghjklmnpqrsss", "aeabcdfghjklmnpqrsss", "aeaabcdfghjklmnpqrssss", "ababa", "123", ""])
        XCTAssertEqual(result.rows.map(\.count), [1, 2, 1, 1, 1, 1])
        XCTAssertEqual(result.invalidCount, 2)
        XCTAssertEqual(result.total, 9)
        XCTAssertEqual(result.peakLabel, "第 2 位起十五连辅音")
        XCTAssertTrue(result.reconciles)
    }

    func testEmptyInputHasNilPercentagesAndNoPeak() {
        let result = WordbookEnglishFirstQuindecupleConsonantPositionDistribution(words: [])
        XCTAssertEqual(result.total, 0)
        XCTAssertTrue(result.rows.allSatisfy { $0.percentage == nil })
        XCTAssertNil(result.invalidPercentage)
        XCTAssertNil(result.peakLabel)
        XCTAssertTrue(result.reconciles)
    }

    func testExtractsLettersAndIgnoresCase() {
        // B-c-d-f-g-h-j-k-l-m-n-p-q 忽略连字符后 bcdfghjklmnpq 第1位起十五连辅音；Skyxgzbklmnpq 中 skyxgzbklmnpqrs 十五连辅音（y 按辅音计）第1位起；aeiou 无十五连辅音。
        let result = WordbookEnglishFirstQuindecupleConsonantPositionDistribution(words: ["B-c-d-f-g-h-j-k-l-m-n-p-q-r-s", "Skyxgzbklmnpqrs", "aeiou"])
        XCTAssertEqual(result.rows.map(\.count), [2, 0, 0, 0, 0, 1])
        XCTAssertEqual(result.invalidCount, 0)
        XCTAssertTrue(result.reconciles)
    }

    func testFifthPositionAndPeakTieUsesFirstBucket() {
        // aeaabcdfghjklmnpqrssss 第5位起十五连辅音；bcdfghjklmnpqrssa 第1位起，并列取最前。
        let result = WordbookEnglishFirstQuindecupleConsonantPositionDistribution(words: ["aeaabcdfghjklmnpqrssss", "bcdfghjklmnpqrssa"])
        XCTAssertEqual(result.rows.map(\.count), [1, 0, 0, 0, 1, 0])
        XCTAssertEqual(result.peakLabel, "第 1 位起十五连辅音")
        XCTAssertTrue(result.reconciles)
    }
}
