import Foundation

/// Rust 引擎的 Swift 封装（C ABI，见 Shared/QingjianFFI.h）。
/// App 与键盘扩展是两个进程，各自持有一份实例。
final class QingjianEngine {
    static let shared = QingjianEngine()

    private var state: UnsafeMutableRawPointer?
    private(set) var ready = false
    private(set) var lastError = ""

    init() {
        guard
            let dict = Self.dataPath(name: "dict"),
            let lm = Self.dataPath(name: "lm-top8")
        else {
            lastError = "找不到数据文件 dict.qj / lm-top8.qj"
            return
        }
        state = qj_create(dict, lm)
        ready = state != nil
        if !ready { lastError = "qj_create 失败" }
    }

    deinit {
        if let state { qj_destroy(state) }
    }

    /// 数据文件：扩展包内优先；容器 App 从内嵌的键盘 appex 里找。
    static func dataPath(name: String) -> String? {
        if let p = Bundle.main.path(forResource: name, ofType: "qj") { return p }
        if let plugIns = Bundle.main.builtInPlugInsPath {
            let appex = (plugIns as NSString).appendingPathComponent("QingjianKeyboard.appex")
            if let b = Bundle(path: appex), let p = b.path(forResource: name, ofType: "qj") {
                return p
            }
        }
        return nil
    }

    var isComposing: Bool {
        guard let state else { return false }
        return qj_is_composing(state) != 0
    }

    var preedit: String {
        guard let state else { return "" }
        return readString { qj_preedit(state, $0, $1) }
    }

    var candidates: [String] {
        guard let state else { return [] }
        let n = qj_candidate_count(state)
        return (0..<n).map { i in readString { qj_candidate(state, i, $0, $1) } }
    }

    @discardableResult
    func push(_ ch: Character) -> Bool {
        guard let state, let scalar = ch.unicodeScalars.first else { return false }
        return qj_push(state, scalar.value) != 0
    }

    /// 退格。返回 true 表示引擎吃掉了（正在组句）；false 表示壳应直接删文档字符。
    func backspace() -> Bool {
        guard let state else { return false }
        return qj_backspace(state) != 0
    }

    /// 选候选。返回上屏文字（nil 表示没选中）。
    func select(_ index: Int) -> String? {
        guard let state else { return nil }
        guard qj_select(state, index) != 0 else { return nil }
        return lastCommit
    }

    /// 空格。组句中返回首选上屏文字；否则返回 nil（壳自己插空格）。
    func space() -> String? {
        guard let state else { return nil }
        guard qj_space(state) != 0 else { return nil }
        return lastCommit
    }

    /// 回车。组句中返回原样拼音；否则返回 nil（壳自己换行）。
    func commitRaw() -> String? {
        guard let state else { return nil }
        guard qj_commit_raw(state) != 0 else { return nil }
        return lastCommit
    }

    func reset() {
        guard let state else { return }
        qj_reset(state)
    }

    var lastCommit: String {
        guard let state else { return "" }
        return readString { qj_last_commit(state, $0, $1) }
    }

    /// iOS 字体自检（bamboo-slip FontLibrary::system，iOS 分支）。
    static func fontSelfTest() -> String {
        guard let raw = qj_font_self_test() else { return "error: null" }
        defer { qj_free_string(raw) }
        return String(cString: raw)
    }

    private func readString(_ get: (UnsafeMutablePointer<CChar>?, Int) -> Int) -> String {
        let need = get(nil, 0)
        if need == 0 { return "" }
        var buf = [CChar](repeating: 0, count: need + 1)
        _ = get(&buf, buf.count)
        return String(cString: buf)
    }
}
