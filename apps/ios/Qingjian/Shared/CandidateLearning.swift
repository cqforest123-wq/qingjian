import Foundation

/// 候选排序学习的管理面：开关、条数统计、清零代次。
///
/// 学习本身在 Rust 引擎里（`FrequencyLearner`）：选过的候选记次数、
/// 同一拼音下选过的词下次排前面、上下文（n-gram）与自造词一起参与排序，
/// 落盘在学习目录的 `user.tsv` 等文件，只存本机、不联网。
/// 这里只管三件用户看得见的事：开关偏好、已学条数、清零通知。
///
/// 完全访问口径（如实）：学习记录不需要完全访问也能记；但学习目录在
/// App Group 共享容器里，键盘没开「允许完全访问」时进不了共享容器，
/// 只能在自己沙盒里学——主 App 这里看到的条数、开关与清零都只作用于
/// 共享目录那份，传不到没开完全访问的键盘。开了完全访问，两边同一份。
enum CandidateLearning {
    static let enabledKey = "candidateLearningEnabled"
    /// 清零代次：主 App 清零时 +1，键盘下次出现时发现代次变了，
    /// 就把自己内存里的旧表也清掉，免得下次落盘把旧数据写回来。
    static let generationKey = "candidateLearningGeneration"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: KeyboardAppearance.appGroup) ?? .standard
    }

    /// 学习开关（默认开）。关掉后不再记新选择，已学的仍参与排序；
    /// 连已学的一起去掉用清零。
    static var isEnabled: Bool {
        get {
            let d = defaults
            return d.object(forKey: enabledKey) == nil ? true : d.bool(forKey: enabledKey)
        }
        set { defaults.set(newValue, forKey: enabledKey) }
    }

    static var generation: Int { defaults.integer(forKey: generationKey) }

    static func bumpGeneration() {
        defaults.set(generation + 1, forKey: generationKey)
    }

    /// 已学条数（读学习目录各表的数据行，`#` 注释与空行不算；
    /// 最近使用日侧车文件是主表的附属，不重复计数）。
    struct Stats: Equatable {
        var wordEntries = 0        // user.tsv：学过的词
        var wordSelections = 0     // user.tsv 次数合计
        var choiceEntries = 0      // user-choices.tsv：某拼音下选过某词
        var choiceSelections = 0
        var ngramEntries = 0       // user-ngram.tsv：上下文转移
        var userWords = 0          // user-words.tsv：自造词
        var otherEntries = 0       // 降权/敲错/个人英文/形码词
        var totalEntries: Int {
            wordEntries + choiceEntries + ngramEntries + userWords + otherEntries
        }
    }

    static func stats(learnDir: String?) -> Stats {
        guard let learnDir else { return Stats() }
        var s = Stats()
        let words = countedRows(in: learnDir, file: "user.tsv", countColumn: 1)
        s.wordEntries = words.rows
        s.wordSelections = words.selections
        let choices = countedRows(in: learnDir, file: "user-choices.tsv", countColumn: 2)
        s.choiceEntries = choices.rows
        s.choiceSelections = choices.selections
        s.ngramEntries = dataRows(in: learnDir, file: "user-ngram.tsv")
        s.userWords = dataRows(in: learnDir, file: "user-words.tsv")
        s.otherEntries = ["user-demoted.tsv", "user-typos.tsv",
                          "user-english.tsv", "user-code-words.tsv"]
            .map { dataRows(in: learnDir, file: $0) }
            .reduce(0, +)
        return s
    }

    private static func lines(in dir: String, file: String) -> [String] {
        let path = (dir as NSString).appendingPathComponent(file)
        guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init).filter {
            let t = $0.trimmingCharacters(in: .whitespaces)
            return !t.isEmpty && !t.hasPrefix("#")
        }
    }

    private static func dataRows(in dir: String, file: String) -> Int {
        lines(in: dir, file: file).count
    }

    /// 数据行数 + 指定列（0 起）的次数合计；坏行只计行数、不编造次数。
    private static func countedRows(in dir: String, file: String,
                                    countColumn: Int) -> (rows: Int, selections: Int) {
        let rows = lines(in: dir, file: file)
        var selections = 0
        for row in rows {
            let fields = row.split(separator: "\t", omittingEmptySubsequences: false)
            if fields.count > countColumn, let n = Int(fields[countColumn]) {
                selections += max(0, n)
            }
        }
        return (rows.count, selections)
    }
}
