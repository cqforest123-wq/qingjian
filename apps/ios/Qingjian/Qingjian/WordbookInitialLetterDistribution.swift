//! 生词本英文首字母分布的纯逻辑汇总。
import Foundation

struct WordbookInitialLetterDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["A–D", "E–H", "I–L", "M–P", "Q–T", "U–Z"]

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
            let firstLetter = entry.english.unicodeScalars.first { scalar in
                (65...90).contains(scalar.value) || (97...122).contains(scalar.value)
            }
            guard let scalarValue = firstLetter?.value else {
                invalidCount += 1
                continue
            }

            let value = (97...122).contains(scalarValue) ? scalarValue - 32 : scalarValue
            let bucket = min(Int((value - 65) / 4), Self.bucketNames.count - 1)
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
