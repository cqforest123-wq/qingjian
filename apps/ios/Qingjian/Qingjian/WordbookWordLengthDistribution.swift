//! 生词本英文词长分布的纯逻辑汇总。
import Foundation

struct WordbookWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "1–3 个字母", "4–5 个字母", "6–7 个字母", "8–10 个字母", "11 个及以上字母"
    ]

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
            let letterCount = entry.english.reduce(into: 0) { count, character in
                if character.unicodeScalars.contains(where: { scalar in
                    (65...90).contains(scalar.value) || (97...122).contains(scalar.value)
                }) {
                    count += 1
                }
            }
            guard letterCount > 0 else {
                invalidCount += 1
                continue
            }
            let bucket: Int
            switch letterCount {
            case 1...3: bucket = 0
            case 4...5: bucket = 1
            case 6...7: bucket = 2
            case 8...10: bucket = 3
            default: bucket = 4
            }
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
