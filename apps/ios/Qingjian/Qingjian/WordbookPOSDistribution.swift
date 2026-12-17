//! 生词本词性分布的纯逻辑汇总。
import Foundation

struct WordbookPOSDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    let rows: [Row]
    let total: Int

    /// 每个词条只保存一个 `pos` 缩写（如 `n.`、`adj.`）；按整字段归类。
    /// 空值及不属于 Core 词性缩写集合的值并入「未标注」，不猜测或拆分字段。
    init(entries: [QingjianEngine.WordbookEntry]) {
        let totalCount = entries.count
        total = totalCount
        var counts: [String: Int] = [:]
        for entry in entries {
            let value = entry.pos.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = Self.canonicalPOS(value) ?? "未标注"
            counts[name, default: 0] += 1
        }
        rows = counts.map { name, count in
            Row(name: name, count: count,
                percentage: totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100)
        }.sorted {
            $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count
        }
    }

    var reconciles: Bool { rows.reduce(0) { $0 + $1.count } == total }

    private static func canonicalPOS(_ value: String) -> String? {
        switch value.trimmingCharacters(in: CharacterSet(charactersIn: ". ")).lowercased() {
        case "n", "noun": "n."
        case "v", "verb": "v."
        case "adj": "adj."
        case "adv": "adv."
        case "pron": "pron."
        case "prep": "prep."
        case "conj": "conj."
        case "num": "num."
        case "m", "mw": "m."
        case "part": "part."
        case "int", "interj": "int."
        case "phr", "phrase": "phr."
        default: nil
        }
    }
}
