import Foundation

/// 剪贴板历史：纯文本条目存 App Group 共享 defaults，主 App 与键盘扩展共用。
///
/// 权限口径（如实）：键盘扩展读系统剪贴板必须开「允许完全访问」
/// （设置 → 通用 → 键盘 → 键盘 → 青简）。没开时扩展读不到剪贴板，
/// 不收录新条目；面板仍可显示此前已收录的条目并点选上屏。
/// 收录时机：键盘出现或打开剪贴板面板时，且系统剪贴板 changeCount
/// 变过才读一次，避免每次弹键盘都读剪贴板。只存本机、不联网；
/// 验证码/密码这类复制过的内容同样会被收录，主 App 可关闭收录或一键清空。
enum ClipboardHistory {
    struct Entry: Codable, Equatable, Identifiable {
        var text: String
        /// 收录时间（秒，timeIntervalSince1970）。
        var copiedAt: Double
        var id: String { text }
    }

    static let historyKey = "clipboardHistory"
    static let enabledKey = "clipboardHistoryEnabled"
    static let lastChangeCountKey = "clipboardLastChangeCount"
    /// 最多留多少条（新的在前，超出丢最旧的）。
    static let maxEntries = 50
    /// 单条最多多少字；超长的整条不收录（不截断，免得上屏半截还以为是全文）。
    static let maxCharacters = 2000

    static var defaults: UserDefaults {
        UserDefaults(suiteName: KeyboardAppearance.appGroup) ?? .standard
    }

    /// 是否收录新条目（默认开；关掉只停收录，已收录的保留到手动清空）。
    static var isEnabled: Bool {
        get { defaults.object(forKey: enabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: enabledKey) }
    }

    static func entries(defaults: UserDefaults = ClipboardHistory.defaults) -> [Entry] {
        guard let data = defaults.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([Entry].self, from: data)
        else { return [] }
        // 坏数据/旧格式容错：去空、去重（保最新一条的位置）、截到上限。
        var seen = Set<String>()
        var result: [Entry] = []
        for entry in decoded where !entry.text.isEmpty && !seen.contains(entry.text) {
            seen.insert(entry.text)
            result.append(entry)
            if result.count >= maxEntries { break }
        }
        return result
    }

    /// 纯逻辑：把一条新文本并入历史。空白/超长不收录返回原样；
    /// 已存在的移到最前并更新时间；超出上限丢最旧的。
    static func merged(_ existing: [Entry], adding text: String, now: Date) -> [Entry] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, text.count <= maxCharacters else { return existing }
        var result = existing.filter { $0.text != text }
        result.insert(Entry(text: text, copiedAt: now.timeIntervalSince1970), at: 0)
        return Array(result.prefix(maxEntries))
    }

    /// 收录一条（返回是否真的收了）。开关关着时不收。
    @discardableResult
    static func record(_ text: String,
                       defaults: UserDefaults = ClipboardHistory.defaults,
                       now: Date = Date()) -> Bool {
        guard defaults.object(forKey: enabledKey) as? Bool ?? true else { return false }
        let before = entries(defaults: defaults)
        let after = merged(before, adding: text, now: now)
        guard after != before else { return false }
        save(after, defaults: defaults)
        return true
    }

    static func remove(_ text: String,
                       defaults: UserDefaults = ClipboardHistory.defaults) {
        save(entries(defaults: defaults).filter { $0.text != text }, defaults: defaults)
    }

    static func clear(defaults: UserDefaults = ClipboardHistory.defaults) {
        defaults.removeObject(forKey: historyKey)
        defaults.removeObject(forKey: lastChangeCountKey)
    }

    static func count(defaults: UserDefaults = ClipboardHistory.defaults) -> Int {
        entries(defaults: defaults).count
    }

    private static func save(_ entries: [Entry], defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: historyKey)
        }
    }
}
