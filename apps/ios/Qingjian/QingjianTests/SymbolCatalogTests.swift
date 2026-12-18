//! 符号目录原生键盘集合与常用置顶的回归测试。
import XCTest
@testable import Qingjian

final class SymbolCatalogTests: XCTestCase {
    func testNativePunctuationPageSymbolsArePresent() {
        let required = [
            "[", "]", "{", "}", "#", "%", "^", "*", "+", "=", "_", "\\", "|", "~",
            "<", ">", "€", "£", "¥", "•", ".", ",", "?", "!", "'",
        ]
        let available = Set(SymbolCatalog.Category.allCases
            .filter { $0 != .frequent }
            .flatMap { SymbolCatalog.symbols(in: $0) })

        XCTAssertEqual(Set(required).subtracting(available), [])
    }

    func testDefaultFrequentIncludesUnderscoreAndCaret() {
        XCTAssertTrue(SymbolCatalog.defaultFrequent.contains("_"))
        XCTAssertTrue(SymbolCatalog.defaultFrequent.contains("^"))
    }
}
