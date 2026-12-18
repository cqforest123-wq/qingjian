//! 生词本英文词组构成分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishPhraseCompositionDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["单词（1 词）", "2 词词组", "3 词词组", "4 词及以上词组"]

    let rows: [Row]
    let total: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let totalCount = entries.count
        total = totalCount
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let tokens = entry.english.split { $0.isWhitespace || $0 == "-" }
            let wordCount = tokens.reduce(into: 0) { count, token in
                if token.unicodeScalars.contains(where: { (0x41...0x5A).contains($0.value) || (0x61...0x7A).contains($0.value) }) {
                    count += 1
                }
            }
            guard wordCount > 0 else {
                invalidCount += 1
                continue
            }

            let bucket = min(wordCount - 1, Self.bucketNames.count - 1)
            counts[bucket] += 1
        }

        func percentage(_ count: Int) -> Double {
            totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = percentage(invalidCount)
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }
}
