//! 生词本英文平均单词长度分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishAverageWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "平均 3 个字母及以下",
        "平均大于 3 至 4 个字母",
        "平均大于 4 至 5 个字母",
        "平均大于 5 至 6 个字母",
        "平均大于 6 个字母",
    ]

    let rows: [Row]
    let total: Int
    let validCount: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let entryTotal = entries.count
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            guard let averageLength = Self.averageWordLength(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if averageLength <= 3 {
                bucket = 0
            } else if averageLength <= 4 {
                bucket = 1
            } else if averageLength <= 5 {
                bucket = 2
            } else if averageLength <= 6 {
                bucket = 3
            } else {
                bucket = 4
            }
            counts[bucket] += 1
        }

        let validTotal = counts.reduce(0, +)
        rows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }
        total = entryTotal
        validCount = validTotal
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool {
        rows.reduce(0) { $0 + $1.count } == validCount && validCount + anomalyCount == total
    }

    private static func averageWordLength(in english: String) -> Double? {
        var wordCount = 0
        var letterCount = 0
        var currentWordLength = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                currentWordLength += 1
                letterCount += 1
            } else if currentWordLength > 0 {
                wordCount += 1
                currentWordLength = 0
            }
        }

        if currentWordLength > 0 {
            wordCount += 1
        }
        guard wordCount > 0 else { return nil }
        return Double(letterCount) / Double(wordCount)
    }
}
