import Foundation

/// 常用短语：整句原文存 App Group 共享 defaults，主 App 与键盘扩展共用。
///
/// 与个人词库的区别（如实）：个人词库是「中文词 → 英文译文」，
/// 打拼音时进候选译词；常用短语是整句原文（如地址、问候、固定回复），
/// 不参与拼音候选，键盘底部点「短语」打开面板、点一条整句上屏。
/// 也不用「允许完全访问」：短语是用户自己在主 App 里加的，
/// 不读系统剪贴板。只存本机、不联网。
enum PhraseLibrary {
    static let phrasesKey = "commonPhrases"
    /// 最多留多少条（用户自备的固定句，够用即可，防误加爆列表）。
    static let maxPhrases = 100
    /// 单条最多多少字；超长的整条不收（不截断，免得上屏半截）。
    static let maxCharacters = 500

    static var defaults: UserDefaults {
        UserDefaults(suiteName: KeyboardAppearance.appGroup) ?? .standard
    }

    static func phrases(defaults: UserDefaults = PhraseLibrary.defaults) -> [String] {
        guard let stored = defaults.stringArray(forKey: phrasesKey) else { return [] }
        // 坏数据/旧格式容错：去空白条、去重（保先出现的位置）、截到上限。
        var seen = Set<String>()
        var result: [String] = []
        for phrase in stored {
            let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { continue }
            seen.insert(trimmed)
            result.append(trimmed)
            if result.count >= maxPhrases { break }
        }
        return result
    }

    /// 纯逻辑：把一条新短语并入列表（加在末尾，用户排的顺序不乱）。
    /// 空白/超长/重复/已满返回 nil，调用方据此明说原因，不静默吞掉。
    static func adding(_ phrase: String, to existing: [String]) -> [String]? {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maxCharacters,
              !existing.contains(trimmed), existing.count < maxPhrases
        else { return nil }
        return existing + [trimmed]
    }

    /// 添加一条。成功返回 nil；失败返回给用户看的原因。
    @discardableResult
    static func add(_ phrase: String,
                    defaults: UserDefaults = PhraseLibrary.defaults) -> String? {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "短语不能为空。" }
        if trimmed.count > maxCharacters {
            return "太长了：单条最多 \(maxCharacters) 字，这条 \(trimmed.count) 字，没存。"
        }
        let existing = phrases(defaults: defaults)
        if existing.contains(trimmed) { return "已有相同短语，没重复添加。" }
        if existing.count >= maxPhrases {
            return "已满 \(maxPhrases) 条，先删几条再加。"
        }
        defaults.set(existing + [trimmed], forKey: phrasesKey)
        return nil
    }

    static func remove(_ phrase: String,
                       defaults: UserDefaults = PhraseLibrary.defaults) {
        defaults.set(phrases(defaults: defaults).filter { $0 != phrase },
                     forKey: phrasesKey)
    }

    static func count(defaults: UserDefaults = PhraseLibrary.defaults) -> Int {
        phrases(defaults: defaults).count
    }
}
