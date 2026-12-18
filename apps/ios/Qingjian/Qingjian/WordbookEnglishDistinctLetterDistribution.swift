//! 生词本英文不同字母数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishDistinctLetterDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["1–2 个", "3 个", "4 个", "5 个", "6 个及以上"]

    let rows: [Row]
    let total: Int
    let validCount: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let entryTotal = entries.count
        total = entryTotal
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let distinctCount = Self.distinctLetterCount(in: entry.english)
            guard distinctCount > 0 else {
                invalidCount += 1
                continue
            }

            let bucket = distinctCount <= 2 ? 0 : min(distinctCount - 2, Self.bucketNames.count - 1)
            counts[bucket] += 1
        }

        let validTotal = counts.reduce(0, +)
        validCount = validTotal
        rows = counts.indices.map { index in
            let percentage = validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            return Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage)
        }
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func distinctLetterCount(in english: String) -> Int {
        var letters = Set<UInt32>()
        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) {
                letters.insert(value + 0x20)
            } else if (0x61...0x7A).contains(value) {
                letters.insert(value)
            }
        }
        return letters.count
    }
}
