import Foundation

/// Rust 引擎的 Swift 封装（C ABI，见 Shared/QingjianFFI.h）。
/// App 与键盘扩展是两个进程，各自持有一份实例。
final class QingjianEngine {
    static let shared = QingjianEngine()

    private var state: UnsafeMutableRawPointer?
    private(set) var ready = false
    private(set) var lastError = ""
    /// 学习数据目录（`<dir>/user.tsv`）。App Group 共享容器优先，
    /// 拿不到时退回本进程的 Application Support（两进程不共享，只在内存里各学各的）。
    private(set) var learnDir: String?
    /// App Group 容器是否可用（签名构建才有；模拟器无签名构建返回 nil）。
    private(set) var appGroupAvailable = false
    /// 英文译词表是否装上（glossary-en.qj，mmap）。
    private(set) var glossLoaded = false

    /// 译词开关（默认开）。存 App Group 共享 defaults，主 App 改、键盘读；
    /// App Group 不可用时退回本进程 standard（两进程不共享）。
    static var glossDefaults: UserDefaults {
        UserDefaults(suiteName: "group.com.predestina.qingjian") ?? .standard
    }
    static var glossEnabledPref: Bool {
        get {
            let d = glossDefaults
            return d.object(forKey: "glossEnabled") == nil ? true : d.bool(forKey: "glossEnabled")
        }
        set { glossDefaults.set(newValue, forKey: "glossEnabled") }
    }

    init() {
        guard
            let dict = Self.dataPath(name: "dict"),
            let lm = Self.dataPath(name: "lm-top8")
        else {
            lastError = "找不到数据文件 dict.qj / lm-top8.qj"
            return
        }
        let learn = Self.resolveLearnDir()
        learnDir = learn.dir
        appGroupAvailable = learn.appGroup
        if let dir = learn.dir {
            state = qj_create_with_learn_dir(dict, lm, dir)
        } else {
            state = qj_create(dict, lm)
        }
        ready = state != nil
        if !ready { lastError = "qj_create 失败" }
        if let state, let gloss = Self.dataPath(name: "glossary-en") {
            glossLoaded = qj_load_glossary(state, gloss) != 0
        }
        applyGlossPref()
    }

    /// 把译词开关偏好同步进引擎（键盘每次出现时调，主 App 改完即时生效）。
    func applyGlossPref() {
        guard let state else { return }
        qj_set_gloss_enabled(state, Self.glossEnabledPref ? 1 : 0)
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

    /// 学习目录：App Group 共享容器优先（`group.com.predestina.qingjian/learning`），
    /// 拿不到（模拟器无签名构建）退回本进程 Application Support。
    /// 目录建不出来返回 nil，引擎退回只在内存里学。
    static func resolveLearnDir() -> (dir: String?, appGroup: Bool) {
        let fm = FileManager.default
        if let container = fm.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.predestina.qingjian"
        ) {
            let dir = container.appendingPathComponent("learning", isDirectory: true)
            if (try? fm.createDirectory(at: dir, withIntermediateDirectories: true)) != nil {
                return (dir.path, true)
            }
            return (dir.path, true)
        }
        if let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let dir = base
                .appendingPathComponent("Qingjian", isDirectory: true)
                .appendingPathComponent("learning", isDirectory: true)
            if (try? fm.createDirectory(at: dir, withIntermediateDirectories: true)) != nil {
                return (dir.path, false)
            }
            return (dir.path, false)
        }
        return (nil, false)
    }

    var isComposing: Bool {
        guard let state else { return false }
        return qj_is_composing(state) != 0
    }

    var preedit: String {
        guard let state else { return "" }
        return readString { qj_preedit(state, $0, $1) }
    }

    /// 光标在拼音行里的字符下标（`preedit` 的字符位置）。
    var cursor: Int {
        guard let state else { return 0 }
        return qj_cursor(state)
    }

    var candidates: [String] {
        guard let state else { return [] }
        let n = qj_candidate_count(state)
        return (0..<n).map { i in readString { qj_candidate(state, i, $0, $1) } }
    }

    /// 每个候选的英文译词（与 candidates 等长；没译词为空串）。
    var candidateGlosses: [String] {
        guard let state else { return [] }
        let n = qj_candidate_count(state)
        return (0..<n).map { i in readString { qj_candidate_gloss(state, i, $0, $1) } }
    }

    /// 点译词上屏英文。返回上屏文字（nil 表示该候选没译词，组合不动）。
    func selectGloss(_ index: Int) -> String? {
        guard let state else { return nil }
        guard qj_select_gloss(state, index) != 0 else { return nil }
        return lastCommit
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

    /// 长按退格：删光标前一整个音节。返回 true 表示引擎吃掉了。
    func deleteSyllable() -> Bool {
        guard let state else { return false }
        return qj_delete_syllable(state) != 0
    }

    /// 光标左移。返回 true 表示移了。
    func cursorLeft() -> Bool {
        guard let state else { return false }
        return qj_cursor_left(state) != 0
    }

    /// 光标右移。返回 true 表示移了。
    func cursorRight() -> Bool {
        guard let state else { return false }
        return qj_cursor_right(state) != 0
    }

    /// 选候选。返回上屏文字（nil 表示没选中；"" 表示前缀词先 hold 住，未立即上屏）。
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

    /// 把学习数据落盘（只在脏时写，原子写入，失败不报错）。
    func flush() {
        guard let state else { return }
        qj_flush(state)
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
